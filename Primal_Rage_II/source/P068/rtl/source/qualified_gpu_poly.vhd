library IEEE;
use IEEE.std_logic_1164.all;  
use IEEE.numeric_std.all; 

library mem;
use work.pGPU.all;

entity gpu_poly is
   port 
   (
      clk2x                : in  std_logic;
      clk2xIndex           : in  std_logic;
      ce                   : in  std_logic;
      reset                : in  std_logic;
      drawer_reset         : in  std_logic;
      
      REPRODUCIBLEGPUTIMING: in  std_logic;
      textureFilter        : in  std_logic_vector(1 downto 0);
      textureFilterStrength: in  std_logic_vector(1 downto 0);
      textureFilter2DOff   : in  std_logic;
      
      error                : out std_logic;
      
      DrawPixelsMask       : in  std_logic;
      interlacedDrawing    : in  std_logic;
      activeLineLSB        : in  std_logic;
      drawingOffsetX       : in  signed(10 downto 0);
      drawingOffsetY       : in  signed(10 downto 0);
      drawingAreaLeft      : in  unsigned(9 downto 0);
      drawingAreaRight     : in  unsigned(9 downto 0);
      drawingAreaTop       : in  unsigned(9 downto 0);
      drawingAreaBottom    : in  unsigned(9 downto 0);
      
      drawModeRec          : out unsigned(11 downto 0);
      drawModeNew          : out std_logic := '0';
      drawmode_dithering   : in  std_logic := '0';
      
      div1                 : inout div_type; 
      div2                 : inout div_type; 
      div3                 : inout div_type; 
      div4                 : inout div_type; 
      div5                 : inout div_type; 
      div6                 : inout div_type; 
      
      fifoOut_idle         : in  std_logic;
      pipeline_busy        : in  std_logic;
      pipeline_stall       : in  std_logic;
      pipeline_new         : out std_logic := '0';
      pipeline_texture     : out std_logic := '0';
      pipeline_transparent : out std_logic := '0';
      pipeline_rawTexture  : out std_logic := '0';
      pipeline_dithering   : out std_logic := '0';
      pipeline_x           : out unsigned(9 downto 0) := (others => '0');
      pipeline_y           : out unsigned(9 downto 0) := (others => '0');
      pipeline_cr          : out unsigned(7 downto 0) := (others => '0');
      pipeline_cg          : out unsigned(7 downto 0) := (others => '0');
      pipeline_cb          : out unsigned(7 downto 0) := (others => '0');
      pipeline_u           : out unsigned(7 downto 0) := (others => '0');
      pipeline_v           : out unsigned(7 downto 0) := (others => '0'); 
      pipeline_filter      : out std_logic := '0';   
      pipeline_u11         : out unsigned(7 downto 0) := (others => '0');
      pipeline_v11         : out unsigned(7 downto 0) := (others => '0');      
      pipeline_uAcc        : out unsigned(7 downto 0) := (others => '0');
      pipeline_vAcc        : out unsigned(7 downto 0) := (others => '0');
      
      proc_idle            : in  std_logic;
      fifo_Valid           : in  std_logic;
      fifo_data            : in  std_logic_vector(31 downto 0);
      requestFifo          : out std_logic := '0';
      done                 : out std_logic := '0';
      CmdDone              : out std_logic := '0';
      
      requestVRAMEnable    : out std_logic;
      requestVRAMXPos      : out unsigned(9 downto 0);
      requestVRAMYPos      : out unsigned(9 downto 0);
      requestVRAMSize      : out unsigned(10 downto 0);
      requestVRAMIdle      : in  std_logic;
      requestVRAMDone      : in  std_logic;
      
      textPalNew           : out std_logic := '0';
      textPalX             : out unsigned(9 downto 0) := (others => '0');
      textPalY             : out unsigned(9 downto 0) := (others => '0');

      vramLineEna          : out std_logic;
      vramLineAddr         : out unsigned(9 downto 0);

      -- build #102: expose fifo_data + pulse when textPalY would become 507
      dbg_b102_fifodata    : out std_logic_vector(31 downto 0) := (others => '0');
      dbg_b102_y507_pulse  : out std_logic := '0'
   );
end entity;

architecture arch of gpu_poly is
   -- y span is nonnegative and each coordinate difference is signed13.
   -- Recreate the original 45-bit adjusted dividend with a narrow signed
   -- correction and carry into the 13-bit integer word; low32 are just sign extension.
   function edgeDividend(dx : signed(12 downto 0); dy : signed(12 downto 0)) return signed is
      variable correction : signed(12 downto 0);
      variable upper : signed(12 downto 0);
   begin
      correction := dy - 1;
      if dx < 0 then correction := -correction;
      elsif dx = 0 then correction := (others => '0'); end if;
      upper := dx;
      if correction < 0 then upper := upper - 1; end if;
      return upper & resize(correction,32);
   end function;
   -- Force exactly one N+1-bit addition to incorporate carry.
   function addCarry(a,b : unsigned; c : std_logic) return unsigned is
      variable v : unsigned(a'length downto 0);
   begin
      v := (a & '1') + (b & c);
      return v(v'high downto 1);
   end function;

   
   type tState is
   (
      IDLE,
      REQUESTCOLOR,
      REQUESTPOS,
      REQUESTTEXTURE,
      ISSUE,
      SORTVERTICES,
      CALCBOUNDARY1,
      CALCBOUNDARY2,
      CALCCOLOR1,
      CALCCOLOR2,
      CALCCOLOR3,
      CALCCOLOR4,
      CALCTEXTURE1,
      CALCTEXTURE2,
      CALCTEXTURE3,
      CALCTEXTURE4,
      PREPAREHALF,
      PREPAREDECMODE,
      PREPARELINE,
      REQUESTFIRST,
      REQUESTLINE,
      READWAIT,
      PROCPIXELS,
      WAITIMING
   );
   signal state     : tState := IDLE;
   
   signal mulStep             : integer range 0 to 7;
   
   signal drawTiming          : unsigned(31 downto 0);
   signal targetTiming        : unsigned(31 downto 0);
   signal timingPending : std_logic := '0';
   signal timingIncReg,effectiveTarget : unsigned(31 downto 0);
   signal xSpanReg : unsigned(11 downto 0);
   signal ySpanReg : unsigned(12 downto 0);
   -- Vertex order only changes indexes, never coordinate min/max.
   function span3(a,b,c:integer) return unsigned is
       variable lo,hi: integer range -2048 to 2047;
   begin
       lo:=a;hi:=a;
       if b<a then lo:=b;else hi:=b;end if;
       if c<lo then lo:=c;end if;
       if c>hi then hi:=c;end if;
       return unsigned(to_signed(hi,13)-to_signed(lo,13));
   end function;
   
   signal rec_shading         : std_logic := '0';
   signal rec_quad            : std_logic := '0';
   signal rec_texture         : std_logic := '0';
   signal rec_transparency    : std_logic := '0';
   signal rec_rawTexture      : std_logic := '0';
   signal rec_dithering       : std_logic := '0';
   
   type tVertex is record
      x         : integer range -2048 to 2047; 
      y         : integer range -2048 to 2047;    
      r         : unsigned(7 downto 0);
      g         : unsigned(7 downto 0);
      b         : unsigned(7 downto 0);
      u         : unsigned(7 downto 0);
      v         : unsigned(7 downto 0);
   end record;
   -- Received vertex RAM uses one write port and three replicated read ports.
   -- Every field is byte-aligned: XY[63:40], RGB[39:16], UV[15:0].
   signal headerColor : std_logic_vector(23 downto 0) := (others=>'0');
   signal colorValid : std_logic_vector(0 to 3) := (others=>'0');
   type tIndexArray is array(0 to 2) of unsigned(1 downto 0);
   type tWordArray is array(0 to 2) of std_logic_vector(63 downto 0);
   signal vertexIndex : tIndexArray := ("00","01","10");
   signal vertexAddress : tIndexArray;
   signal vertexWord : tWordArray;
   signal vertexRead,vertexWrite : std_logic;
   signal vertexWriteData : std_logic_vector(63 downto 0);
   signal vertexByteEnable : std_logic_vector(7 downto 0);
   signal recSumX,recSumY,recWriteX,recWriteY : signed(11 downto 0);
   function selectIndex(a,b,c : unsigned(1 downto 0); ena,enb,enc : std_logic) return unsigned is
      variable ma,mb,mc : unsigned(1 downto 0);
   begin
      ma := (others=>ena); mb := (others=>enb); mc := (others=>enc);
      return (a and ma) or (b and mb) or (c and mc);
   end function;
   function unpackVertex(w : std_logic_vector(63 downto 0); rgb : std_logic_vector(23 downto 0)) return tVertex is
      variable v : tVertex;
   begin
      v.x:=to_integer(signed(w(63 downto 52))); v.y:=to_integer(signed(w(51 downto 40)));
      v.r:=unsigned(rgb(23 downto 16));v.g:=unsigned(rgb(15 downto 8));v.b:=unsigned(rgb(7 downto 0));
      v.u:=unsigned(w(15 downto 8));v.v:=unsigned(w(7 downto 0));
      return v;
   end function;
   signal rec_index           : integer range 0 to 3;
   
   signal rec_textPalX        : unsigned(9 downto 0) := (others => '0');   
   signal rec_textPalY        : unsigned(9 downto 0) := (others => '0');

   signal quadFirst           : std_logic := '0';
   signal nextQuad            : std_logic := '0';
   
   type tworkVertexArray is array(0 to 2) of tVertex;
   signal vt                  : tworkVertexArray;
   signal coreV, voV, voOther, vpV, vpOther : tVertex;
   -- Preserve upstream tie-priority: flags select exactly one permutation.
   signal s021,s102,s120,s201,s210,s012 : std_logic;
   signal s021raw,s102raw,s120raw,s201raw,s210raw : std_logic;
   signal coreVertex          : integer range 0 to 2;
   signal vo                  : integer range 0 to 1;
   signal vp                  : integer range 0 to 1;
   signal denom               : integer range -16777216 to 16777215;
   
   signal rightFacing         : integer range 0 to 1;
   signal baseCoord           : signed(44 downto 0) := (others => '0');
   signal baseStep            : signed(44 downto 0) := (others => '0');
   signal boundCoordUs        : signed(44 downto 0) := (others => '0');
   signal boundCoordLs        : signed(44 downto 0) := (others => '0');
   
   signal firsthalf           : std_logic := '0';
   signal secondhalf          : std_logic := '0';
   
   signal diffX10             : signed(12 downto 0);
   signal diffX21             : signed(12 downto 0);
   signal diffY10             : signed(12 downto 0);
   signal diffY21             : signed(12 downto 0);










   signal activeDiff10,activeDiff21 : signed(8 downto 0) := (others=>'0');
   signal nextAttr0,nextAttr1,nextAttr2 : unsigned(7 downto 0);
   type tAttr is (ATTR_R,ATTR_G,ATTR_B,ATTR_U,ATTR_V);
   signal nextAttr : tAttr;
   signal dxR                 : unsigned(19 downto 0) := (others => '0'); 
   signal dyR                 : unsigned(19 downto 0) := (others => '0'); 
   signal dxG                 : unsigned(19 downto 0) := (others => '0'); 
   signal dyG                 : unsigned(19 downto 0) := (others => '0');
   signal dxB                 : unsigned(19 downto 0) := (others => '0'); 
   signal dyB                 : unsigned(19 downto 0) := (others => '0');
   signal dxU                 : unsigned(19 downto 0) := (others => '0'); 
   signal dyU                 : unsigned(19 downto 0) := (others => '0');
   signal dxV                 : unsigned(19 downto 0) := (others => '0'); 
   signal dyV                 : unsigned(19 downto 0) := (others => '0');

   signal base_R              : unsigned(19 downto 0) := (others => '0');   
   signal base_G              : unsigned(19 downto 0) := (others => '0');   
   signal base_B              : unsigned(19 downto 0) := (others => '0');   
   signal base_U              : unsigned(19 downto 0) := (others => '0');   
   signal base_V              : unsigned(19 downto 0) := (others => '0'); 

   signal muldiv1In1          : signed(8 downto 0);
   signal muldiv1In2          : signed(12 downto 0);


   signal muldiv2In1          : signed(8 downto 0);
   signal muldiv2In2          : signed(12 downto 0);


   signal gradientDiff, gradientDiffClk : signed(21 downto 0) := (others => '0');
   signal detDX10,detDX21,detDY10,detDY21,detDY20 : signed(12 downto 0);
   signal detCross : signed(25 downto 0);
   signal sharedGradientNumerator : signed(44 downto 0);    
   
   signal step_R : unsigned(19 downto 0);
   signal step_G : unsigned(19 downto 0);
   signal step_B : unsigned(19 downto 0);
   signal step_U : unsigned(19 downto 0);
   signal step_V : unsigned(19 downto 0);
   signal edgeSub : std_logic;
   signal edgeMask : signed(44 downto 0);
   signal edgeCarry : signed(1 downto 0);
   signal lineBaseNext,lineBoundNext : signed(44 downto 0);
   signal edgeBaseStep : signed(44 downto 0) := (others => '0');
   signal edgeVp : integer range -4096 to 4095;
   signal halfDiff : signed(12 downto 0);
   signal halfMulStep : signed(44 downto 0);
   signal halfProduct,halfProductReg : signed(44 downto 0) := (others=>'0');
   signal halfCoord : signed(44 downto 0);
   signal halfX : integer range -2048 to 2047;
   signal halfStart : signed(44 downto 0);
   signal mulProduct : signed(32 downto 0);
   signal dxU_4096, dyV_4096 : std_logic := '0';
   signal dyU_zero, dxV_zero : std_logic := '1';
   signal scanX, scanY : unsigned(11 downto 0);
   signal mulIn1              : unsigned(19 downto 0);
   signal mulIn2              : unsigned(12 downto 0);
   signal mulResult32         : unsigned(19 downto 0) := (others => '0'); 
   signal mulResult32clk      : unsigned(19 downto 0) := (others => '0'); 

   signal work_R              : unsigned(19 downto 0) := (others => '0');   
   signal work_G              : unsigned(19 downto 0) := (others => '0');   
   signal work_B              : unsigned(19 downto 0) := (others => '0');   
   signal work_U              : unsigned(19 downto 0) := (others => '0');   
   signal work_V              : unsigned(19 downto 0) := (others => '0'); 

   signal vo_diff             : integer range -4096 to 4095;
   signal vp_diff             : integer range -4096 to 4095;
   

   signal yCoord              : integer range -2048 to 2047; 
   signal yBound              : integer range -2048 to 2047; 
   signal xStart,xEnd : signed(44 downto 0);
   signal lineBaseX,lineBoundX : signed(44 downto 0) := (others=>'0');
   signal lineBoundStep : signed(44 downto 0);
   signal decMode             : integer range 0 to 1;
   
   signal xPos                : signed(11 downto 0) := (others => '0'); 
   signal yPos                : signed(10 downto 0) := (others => '0'); 
   signal xStop               : signed(11 downto 0) := (others => '0'); 
   signal xSize               : unsigned(10 downto 0) := (others => '0'); 

   signal firstPixel          : std_logic;   
   
   signal filterStrength      : integer range 0 to 4;
   signal filter_on           : std_logic;
   signal filter_maxU         : unsigned(7 downto 0);
   signal filter_maxV         : unsigned(7 downto 0);
   
   signal timeout             : integer range 0 to 1048575 := 0;
   
   -- The row base is the gradient plane evaluated at x=0 in modular 20-bit arithmetic.
   -- PREPAREHALF and PREPARELINE never overlap, so share each multiplier.
   signal prepareY : signed(11 downto 0);
   signal gradientCoord : signed(11 downto 0);
    signal macB : signed(12 downto 0);
   signal rowMultiplier : signed(12 downto 0);
   signal rowR, rowInitR, macAR, macCR, macRR, rowMacR : unsigned(19 downto 0) := (others => '0');
   signal rowG, rowInitG, macAG, macCG, macRG, rowMacG : unsigned(19 downto 0) := (others => '0');
   signal rowB, rowInitB, macAB, macCB, macRB, rowMacB : unsigned(19 downto 0) := (others => '0');
   signal rowU, rowInitU, macAU, macCU, macRU, rowMacU : unsigned(19 downto 0) := (others => '0');
   signal rowV, rowInitV, macAV, macCV, macRV, rowMacV : unsigned(19 downto 0) := (others => '0');
begin 

   -- All writes occur while receiving a FIFO word. Read addresses are
   -- prepared BEFORE the existing ISSUE/SORT clock edge, so vt has the
   -- same sorted vertex values for the existing next state with no bubble.
   effectiveTarget <= targetTiming + timingIncReg when timingPending='1' else targetTiming;
   vertexRead <= '1' when ce='1' and reset='0' and drawer_reset='0' and (state=ISSUE or state=SORTVERTICES) else '0';
   vertexWrite <= '1' when ce='1' and reset='0' and drawer_reset='0' and fifo_Valid='1' and
                 (state=REQUESTPOS or state=REQUESTCOLOR or state=REQUESTTEXTURE) else '0';
   -- Offset-negative branch formerly used unsigned position then truncated
   -- to signed11. Low eleven bits of signed and unsigned addition are equal.
   recSumX <= resize(drawingOffsetX,12) + resize(signed(fifo_data(10 downto 0)),12);
   recSumY <= resize(drawingOffsetY,12) + resize(signed(fifo_data(26 downto 16)),12);
   recWriteX <= resize(recSumX(10 downto 0),12) when drawingOffsetX<0 else recSumX;
   recWriteY <= resize(recSumY(10 downto 0),12) when drawingOffsetY<0 else recSumY;
   vertexWriteData <= std_logic_vector(recWriteX) & std_logic_vector(recWriteY) & x"0000000000" when state=REQUESTPOS else
                      x"000000" & fifo_data(7 downto 0) & fifo_data(15 downto 8) & fifo_data(23 downto 16) & x"0000" when state=REQUESTCOLOR else
                      x"000000000000" & fifo_data(7 downto 0) & fifo_data(15 downto 8);
   vertexByteEnable <= "11100000" when state=REQUESTPOS else "00011100" when state=REQUESTCOLOR else "00000011";
   vertexAddress(0) <= "00" when state=ISSUE and (rec_quad='0' or quadFirst='1') else "10" when state=ISSUE else
      selectIndex(vertexIndex(0),vertexIndex(1),vertexIndex(2),s012 or s021,s102 or s120,s201 or s210);
   vertexAddress(1) <= "01" when state=ISSUE else
      selectIndex(vertexIndex(0),vertexIndex(1),vertexIndex(2),s102 or s201,s012 or s210,s021 or s120);
   vertexAddress(2) <= "10" when state=ISSUE and (rec_quad='0' or quadFirst='1') else "11" when state=ISSUE else
      selectIndex(vertexIndex(0),vertexIndex(1),vertexIndex(2),s120 or s210,s021 or s201,s012 or s102);
   vertexPorts: for i in 0 to 2 generate
      signal rgb : std_logic_vector(23 downto 0);
   begin
      mem : entity work.gpu_vertex_ram
         port map(clk=>clk2x,wr_en=>vertexWrite,wr_addr=>to_unsigned(rec_index,2),
                  wr_data=>vertexWriteData,byte_en=>vertexByteEnable,
                  rd_en=>vertexRead,rd_addr=>vertexAddress(i),q=>vertexWord(i));
      rgb <= vertexWord(i)(39 downto 16) when colorValid(to_integer(vertexIndex(i)))='1' else headerColor;
      vt(i) <= unpackVertex(vertexWord(i),rgb);
   end generate;
   process(clk2x)
   begin
      if rising_edge(clk2x) then
         if vertexRead='1' then vertexIndex<=vertexAddress; end if;
      end if;
   end process;
   coreV <= vt(0) when coreVertex=0 else vt(1) when coreVertex=1 else vt(2);
   voV <= vt(0) when vo=0 else vt(1);
   voOther <= vt(1) when vo=0 else vt(0);
   vpV <= vt(1) when vp=0 else vt(2);
   vpOther <= vt(2) when vp=0 else vt(1);
   s021raw <= '1' when vt(0).y <= vt(2).y and vt(2).y <= vt(1).y else '0';
   s102raw <= '1' when vt(1).y <= vt(0).y and vt(0).y <= vt(2).y else '0';
   s120raw <= '1' when vt(1).y <= vt(2).y and vt(2).y <= vt(0).y else '0';
   s201raw <= '1' when vt(2).y <= vt(0).y and vt(0).y <= vt(1).y else '0';
   s210raw <= '1' when vt(2).y <= vt(1).y and vt(1).y <= vt(0).y else '0';
   s021 <= s021raw;
   s102 <= s102raw and not s021raw;
   s120 <= s120raw and not (s021raw or s102raw);
   s201 <= s201raw and not (s021raw or s102raw or s120raw);
   s210 <= s210raw and not (s021raw or s102raw or s120raw or s201raw);
   s012 <= not (s021raw or s102raw or s120raw or s201raw or s210raw);
   prepareY <= to_signed(voV.y,12) when firsthalf = '1' else to_signed(vpV.y,12);
   gradientCoord <= prepareY when state = PREPAREHALF else signed(scanX);
   macB <= resize(gradientCoord,13) when state = PREPAREHALF or state = PREPARELINE else to_signed(1,13);
   rowMultiplier <= to_signed(-1,13) when decMode=1 else to_signed(1,13);
   rowInitR <= work_R when firsthalf = '1' and rec_shading = '1' else base_R;

   -- Same MAC performs a plane initialization, a row origin, or a pixel step.
   macAR <= dyR when state = PREPAREHALF else dxR when state = PREPARELINE else step_R;
   macCR <= rowInitR when state = PREPAREHALF else rowR when state = PREPARELINE else work_R;
   iMacR: entity work.gpu_dsp_mac20
     port map(a=>macAR, c=>macCR, b=>macB, result=>macRR);
   -- Hard DSP sum-of-products implements the modulo 20-bit row update.
   iRowMacR: entity work.gpu_dsp_mac20
      port map(a=>dyR,c=>rowR,b=>rowMultiplier,result=>rowMacR);
   rowInitG <= work_G when firsthalf = '1' and rec_shading = '1' else base_G;

   -- Same MAC performs a plane initialization, a row origin, or a pixel step.
   macAG <= dyG when state = PREPAREHALF else dxG when state = PREPARELINE else step_G;
   macCG <= rowInitG when state = PREPAREHALF else rowG when state = PREPARELINE else work_G;
   iMacG: entity work.gpu_dsp_mac20
     port map(a=>macAG, c=>macCG, b=>macB, result=>macRG);
   -- Hard DSP sum-of-products implements the modulo 20-bit row update.
   iRowMacG: entity work.gpu_dsp_mac20
      port map(a=>dyG,c=>rowG,b=>rowMultiplier,result=>rowMacG);
   rowInitB <= work_B when firsthalf = '1' and rec_shading = '1' else base_B;

   -- Same MAC performs a plane initialization, a row origin, or a pixel step.
   macAB <= dyB when state = PREPAREHALF else dxB when state = PREPARELINE else step_B;
   macCB <= rowInitB when state = PREPAREHALF else rowB when state = PREPARELINE else work_B;
   iMacB: entity work.gpu_dsp_mac20
     port map(a=>macAB, c=>macCB, b=>macB, result=>macRB);
   -- Hard DSP sum-of-products implements the modulo 20-bit row update.
   iRowMacB: entity work.gpu_dsp_mac20
      port map(a=>dyB,c=>rowB,b=>rowMultiplier,result=>rowMacB);
   rowInitU <= work_U when firsthalf = '1' and rec_texture = '1' else base_U;

   -- Same MAC performs a plane initialization, a row origin, or a pixel step.
   macAU <= dyU when state = PREPAREHALF else dxU when state = PREPARELINE else step_U;
   macCU <= rowInitU when state = PREPAREHALF else rowU when state = PREPARELINE else work_U;
   iMacU: entity work.gpu_dsp_mac20
     port map(a=>macAU, c=>macCU, b=>macB, result=>macRU);
   -- Hard DSP sum-of-products implements the modulo 20-bit row update.
   iRowMacU: entity work.gpu_dsp_mac20
      port map(a=>dyU,c=>rowU,b=>rowMultiplier,result=>rowMacU);
   rowInitV <= work_V when firsthalf = '1' and rec_texture = '1' else base_V;

   -- Same MAC performs a plane initialization, a row origin, or a pixel step.
   macAV <= dyV when state = PREPAREHALF else dxV when state = PREPARELINE else step_V;
   macCV <= rowInitV when state = PREPAREHALF else rowV when state = PREPARELINE else work_V;
   iMacV: entity work.gpu_dsp_mac20
     port map(a=>macAV, c=>macCV, b=>macB, result=>macRV);
   -- Hard DSP sum-of-products implements the modulo 20-bit row update.
   iRowMacV: entity work.gpu_dsp_mac20
      port map(a=>dyV,c=>rowV,b=>rowMultiplier,result=>rowMacV);
   step_R <= mulResult32clk when state = CALCCOLOR4 or state = CALCTEXTURE4 else dxR;
   step_G <= mulResult32clk when state = CALCCOLOR4 or state = CALCTEXTURE4 else dxG;
   step_B <= mulResult32clk when state = CALCCOLOR4 or state = CALCTEXTURE4 else dxB;
   step_U <= mulResult32clk when state = CALCCOLOR4 or state = CALCTEXTURE4 else dxU;
   step_V <= mulResult32clk when state = CALCCOLOR4 or state = CALCTEXTURE4 else dxV;
   edgeSub <= '1' when decMode = 1 else '0';
   edgeMask <= (others => edgeSub);
   edgeCarry <= '0' & edgeSub;
   -- Slope and coordinate stay in their intrinsic base/short edge order.
   -- rightFacing is stable from CALCBOUNDARY2 until next polygon; secondhalf
   -- is 1 for the upper half and 0 for the lower half after PREPAREHALF.
   lineBoundStep <= boundCoordUs when secondhalf='1' else boundCoordLs;
   lineBaseNext <= signed(addCarry(unsigned(lineBaseX),unsigned(baseStep xor edgeMask),edgeSub));
   lineBoundNext <= signed(addCarry(unsigned(lineBoundX),unsigned(lineBoundStep xor edgeMask),edgeSub));
   -- Only xStart/xEnd(43:32) are consumers of the orientation mux.
   xStart <= lineBoundX when rightFacing=0 else lineBaseX;
   xEnd <= lineBaseX when rightFacing=0 else lineBoundX;
   -- Precompute first half before leaving CALCBOUNDARY2, second
   -- half while first PREPAREHALF consumes the registered product.
   halfDiff <= to_signed(vo_diff,13) when state=CALCBOUNDARY2 else to_signed(edgeVp,13);
   halfMulStep <= baseStep when state=CALCBOUNDARY2 else edgeBaseStep;
   halfProduct <= resize(halfDiff * halfMulStep,45);
   halfCoord <= baseCoord + halfProductReg;
   halfX <= voV.x when firsthalf = '1' else vpV.x;
   halfStart <= to_signed(halfX,13) & x"FFFFF800";
   requestFifo <= '1' when (state = REQUESTCOLOR or state = REQUESTPOS or state = REQUESTTEXTURE) else '0';
   
   requestVRAMEnable <= '1'                        when (state = REQUESTLINE and requestVRAMIdle = '1' and pipeline_stall = '0') else '0';
   requestVRAMXPos   <= unsigned(xPos(9 downto 0)) when (state = REQUESTLINE and pipeline_stall = '0') else (others => '0');
   requestVRAMYPos   <= unsigned(yPos(9 downto 0)) when (state = REQUESTLINE and pipeline_stall = '0') else (others => '0');
   requestVRAMSize   <= xSize                      when (state = REQUESTLINE and pipeline_stall = '0') else (others => '0');
   
   vramLineEna  <= '1' when (state = PROCPIXELS) else '0';
   vramLineAddr <= unsigned(xPos(9 downto 0)) when (state = PROCPIXELS) else (others => '0');
   
   
   
   
   -- Static signed two-product difference; no internal clocks.
   iGradientCross : entity work.gpu_dsp_cross
     generic map(WA=>9, WB=>13, WO=>22)
     port map(a=>muldiv1In1,b=>muldiv2In1,c=>muldiv1In2,d=>muldiv2In2,result=>gradientDiff);
   sharedGradientNumerator <= resize(gradientDiffClk,33) & x"000";
   detDX10 <= to_signed(vt(1).x,13)-to_signed(vt(0).x,13);
   detDX21 <= to_signed(vt(2).x,13)-to_signed(vt(1).x,13);
   detDY10 <= to_signed(vt(1).y,13)-to_signed(vt(0).y,13);
   detDY21 <= to_signed(vt(2).y,13)-to_signed(vt(1).y,13);
   detDY20 <= to_signed(vt(2).y,13)-to_signed(vt(0).y,13);
   iDetCross : entity work.gpu_dsp_cross
     generic map(WA=>13, WB=>13, WO=>26)
     port map(a=>diffX10,b=>diffX21,c=>diffY21,d=>diffY10,result=>detCross);
   -- Two differences loaded in available setup clocks. Uses prior pair
   -- for the odd numerator while preparing the next even numerator.
   nextAttr <= ATTR_R when state=CALCCOLOR1 else
               ATTR_G when state=CALCCOLOR2 and mulStep=1 else
               ATTR_B when state=CALCCOLOR2 else
               ATTR_U when state=CALCTEXTURE1 else ATTR_V;
   with nextAttr select nextAttr0 <= vt(0).r when ATTR_R, vt(0).g when ATTR_G, vt(0).b when ATTR_B, vt(0).u when ATTR_U, vt(0).v when others;
   with nextAttr select nextAttr1 <= vt(1).r when ATTR_R, vt(1).g when ATTR_G, vt(1).b when ATTR_B, vt(1).u when ATTR_U, vt(1).v when others;
   with nextAttr select nextAttr2 <= vt(2).r when ATTR_R, vt(2).g when ATTR_G, vt(2).b when ATTR_B, vt(2).u when ATTR_U, vt(2).v when others;
   process(clk2x)
   begin
      if rising_edge(clk2x) then
         if ce='1' and reset='0' and drawer_reset='0' then
            if state=CALCCOLOR1 or state=CALCTEXTURE1 or
               (state=CALCCOLOR2 and (mulStep=1 or mulStep=3)) or
               (state=CALCTEXTURE2 and mulStep=1) then
               activeDiff10 <= ('0' & signed(nextAttr1)) - ('0' & signed(nextAttr0));
               activeDiff21 <= ('0' & signed(nextAttr2)) - ('0' & signed(nextAttr1));
            end if;
         end if;
      end if;
   end process;
   muldiv1In1 <= activeDiff10 when mulStep=0 or mulStep=2 or mulStep=4 else activeDiff21;
   muldiv2In1 <= activeDiff21 when mulStep=0 or mulStep=2 or mulStep=4 else activeDiff10;
   muldiv1In2 <= diffY21 when mulStep=0 or mulStep=2 or mulStep=4 else diffX10;
   muldiv2In2 <= diffY10 when mulStep=0 or mulStep=2 or mulStep=4 else diffX21;
   
   -- P015: true low product bits, never a sign-preserving signed resize.
   mulProduct <= signed(mulIn1) * signed(mulIn2);
   mulResult32 <= unsigned(mulProduct(19 downto 0));
   scanX <= unsigned(xStart(43 downto 32)) when xStart(43) = '0' else (others => '0');
   scanY <= unsigned(to_signed(yCoord, 12));
   
   mulIn1 <= dxU when (state = CALCTEXTURE4 and mulStep = 0) else
             dxV when (state = CALCTEXTURE4 and mulStep = 1) else
             dyU when (state = CALCTEXTURE4 and mulStep = 2) else
             dyV when (state = CALCTEXTURE4 and mulStep = 3) else
             dxR when (mulStep = 0) else 
             dxG when (mulStep = 1) else 
             dxB when (mulStep = 2) else 
             dyR when (mulStep = 3) else 
             dyG when (mulStep = 4) else 
             dyB;
             
   mulIn2 <= unsigned(-to_signed(coreV.x,13))
       when (state = CALCTEXTURE4 and mulStep < 2) or (state /= CALCTEXTURE4 and mulStep < 3)
       else unsigned(-to_signed(coreV.y,13));
   
   process (clk2x)
      variable xrec12   : signed(11 downto 0);
      variable yrec12   : signed(11 downto 0);
      variable cull     : std_logic;    
      variable xMax     : integer range 0 to 4095;

      variable cdx10, cdx21, cdx20, cdy10, cdy21, cdy20 : signed(12 downto 0);
      variable timingArea : unsigned(24 downto 0);
      variable timingInc  : unsigned(31 downto 0);
      variable dx1      : signed(44 downto 0);
      variable dx2      : signed(44 downto 0);
      variable dx3      : signed(44 downto 0);
      variable dy1      : signed(12 downto 0);
      variable dy2      : signed(12 downto 0);
      variable dy3      : signed(12 downto 0);
      variable stop     : std_logic;
      variable skip     : std_logic; 
      variable uFilter  : unsigned(10 downto 0);
      variable vFilter  : unsigned(10 downto 0);
   begin
      if rising_edge(clk2x) then
         
         filterStrength <= to_integer(unsigned(textureFilterStrength)) + 1;
         
         -- must be done here, so it also is effected when ce is off = paused
         if (state = READWAIT) then
            if (requestVRAMDone = '1') then
               state <= PROCPIXELS;
            end if;
         end if;
         
          if (reset = '1' or drawer_reset = '1') then
         
            state <= IDLE;
         
         elsif (ce = '1') then
         
            done                 <= '0';
            CmdDone              <= '0';

            drawModeNew          <= '0';
            
            textPalNew           <= '0';
            textPalX             <= (others => '0');
            textPalY             <= (others => '0');
            
            pipeline_new         <= '0';
            pipeline_texture     <= '0';
            pipeline_transparent <= '0';
            pipeline_rawTexture  <= '0';
            pipeline_dithering   <= '0';
            pipeline_x           <= (others => '0');
            pipeline_y           <= (others => '0');
            pipeline_cr          <= (others => '0');
            pipeline_cg          <= (others => '0');
            pipeline_cb          <= (others => '0');
            pipeline_u           <= (others => '0');
            pipeline_v           <= (others => '0');  
            pipeline_filter      <= '0';       
            pipeline_u11         <= (others => '0');
            pipeline_v11         <= (others => '0');            
            pipeline_uAcc        <= (others => '0');
            pipeline_vAcc        <= (others => '0');
            
            div1.start           <= '0';
            div2.start           <= '0';
            div3.start           <= '0';
            div4.start           <= '0';
            div5.start           <= '0';
            div6.start           <= '0';
            
            if (state /= CALCCOLOR2 and state /= CALCTEXTURE2) then
               div1.dividend        <= (others => '0');
               div2.dividend        <= (others => '0');
               div3.dividend        <= (others => '0');
               div4.dividend        <= (others => '0');
               div5.dividend        <= (others => '0');
               div6.dividend        <= (others => '0');
            end if;
            
            div1.divisor         <= (others => '0');
            div2.divisor         <= (others => '0');
            div3.divisor         <= (others => '0');
            div4.divisor         <= (others => '0');
            div5.divisor         <= (others => '0');
            div6.divisor         <= (others => '0');
            
            if (state /= IDLE) then
               drawTiming <= drawTiming + 1;
            end if;
            if timingPending='1' then
               targetTiming<=effectiveTarget;
               timingPending<='0';
            end if;
            
            error <= '0';
            if (state = IDLE) then
               timeout <= 0;
            elsif (timeout < 1048575) then
               timeout  <= timeout + 1;
            else
               error <= '1';
               state <= IDLE;
               done  <= '1';
            end if;
         
            -- Row accumulator updates exactly when original yCoord updates.
            -- INIT occurs before first PREPARELINE, including descending halves.
            if (state = PREPAREHALF or state = PREPAREDECMODE or
                (state = PROCPIXELS and pipeline_stall = '0' and
                 (firstPixel = '0' or pipeline_busy = '0') and xPos + 1 >= xStop)) then
               if state = PREPAREHALF then rowR <= macRR;
               else rowR <= rowMacR; end if;
               if state = PREPAREHALF then rowG <= macRG;
               else rowG <= rowMacG; end if;
               if state = PREPAREHALF then rowB <= macRB;
               else rowB <= rowMacB; end if;
               if state = PREPAREHALF then rowU <= macRU;
               else rowU <= rowMacU; end if;
               if state = PREPAREHALF then rowV <= macRV;
               else rowV <= rowMacV; end if;
            end if;
            case (state) is
            
               when IDLE =>
                  drawTiming   <= (others => '0');
                  targetTiming <= to_unsigned(500, 32);
                  firstPixel   <= '1';
                  filter_maxU  <= x"00";
                  filter_maxV  <= x"00";
                  if (proc_idle = '1' and fifo_Valid = '1' and fifo_data(31 downto 29) = "001") then
                     state             <= REQUESTPOS;
                     rec_index         <= 0;
                     rec_shading       <= fifo_data(28);
                     rec_quad          <= fifo_data(27);
                     quadFirst         <= fifo_data(27);
                     rec_texture       <= fifo_data(26);
                     rec_transparency  <= fifo_data(25);
                     rec_rawTexture    <= fifo_data(24);
                     rec_dithering     <= fifo_data(28) or (fifo_data(26) and (not fifo_data(24)));
                     headerColor <= fifo_data(7 downto 0) & fifo_data(15 downto 8) & fifo_data(23 downto 16);
                     colorValid <= (others=>'0');
                  end if;
                              
               when REQUESTCOLOR =>
                  drawTiming   <= (others => '0');
                  if (fifo_Valid = '1') then
                     state             <= REQUESTPOS;
                     colorValid(rec_index)<='1';
                  end if;   
                  
               when REQUESTPOS =>
                  drawTiming   <= (others => '0');
                  if (fifo_Valid = '1') then
                     if (rec_texture = '1') then
                        state    <= REQUESTTEXTURE;  
                     elsif ((rec_quad = '1' and rec_index = 3) or (rec_quad = '0' and rec_index = 2)) then
                        state    <= ISSUE; 
                        CmdDone  <= '1';                        
                     else
                        rec_index <= rec_index +1;
                        if (rec_shading = '1') then
                           state  <= REQUESTCOLOR;
                        else
                           state  <= REQUESTPOS;
                        end if;
                     end if;
                  end if;
                  
               when REQUESTTEXTURE =>
                  drawTiming   <= (others => '0');
                  if (fifo_Valid = '1') then
                     if (rec_index = 0) then
                        rec_textPalX  <= unsigned(fifo_data(21 downto 16)) & "0000";
                        -- build #160: RESTORE 10-bit Y extraction. B94 truncated to 9 bits based on
                        -- misdiagnosed lpadv investigation (lpadv was actually an MRA loader bug,
                        -- not a pixel-pipeline bug — see [[zn1-mra-repeat-bug-root-cause]]). MAME
                        -- stream for DoA++ shows 267 of 2270 textured polys use extended Y CLUTs
                        -- (Y >= 512) via bit 15 of polygon CLUT word. ZN-1 has 2 MB VRAM
                        -- (1024×1024) and games use the extended Y region for portrait CLUTs.
                        rec_textPalY  <= unsigned(fifo_data(31 downto 22));
                     end if;
                     if (rec_index = 1) then
                        drawModeRec   <= unsigned(fifo_data(27 downto 16));
                        drawModeNew   <= '1';
                     end if;
                     if (rec_index = 2) then
                        textPalX    <= rec_textPalX;
                        textPalY    <= rec_textPalY;
                        textPalNew  <= '1';
                     end if;
                     
                     if ((rec_quad = '1' and rec_index = 3) or (rec_quad = '0' and rec_index = 2)) then
                        state    <= ISSUE;  
                        CmdDone  <= '1'; 
                     else
                        rec_index <= rec_index +1;
                        if (rec_shading = '1') then
                           state  <= REQUESTCOLOR;
                        else
                           state  <= REQUESTPOS;
                        end if;
                     end if;
                  end if;
            
               when ISSUE =>
                  state    <= SORTVERTICES;
                  nextQuad <= '0';
                  if (rec_quad = '0' or quadFirst = '1') then
                     quadFirst <= '0';
                     if (rec_quad = '1') then
                        nextQuad <= '1';
                     end if;
                  else
                  end if;
                  if (drawingAreaLeft > drawingAreaRight or drawingAreaTop > drawingAreaBottom) then
                     if (REPRODUCIBLEGPUTIMING = '1') then
                        state <= WAITIMING;
                     else
                        state <= IDLE;
                        done  <= '1';
                     end if;
                  end if; 

               when SORTVERTICES =>
                  state     <= CALCBOUNDARY1;
                  firsthalf <= '1';
                  xSpanReg <= resize(span3(vt(0).x,vt(1).x,vt(2).x),12);
                  ySpanReg <= span3(vt(0).y,vt(1).y,vt(2).y)+1;
                  
                  if (vt(0).u >= vt(1).u and vt(0).u >= vt(2).u) then 
                     filter_maxU <= vt(0).u; 
                  elsif (vt(1).u >= vt(0).u and vt(1).u >= vt(2).u) then 
                     filter_maxU <= vt(1).u; 
                  else
                     filter_maxU <= vt(2).u; 
                  end if;
                  
                  if (vt(0).v >= vt(1).v and vt(0).v >= vt(2).v) then 
                     filter_maxV <= vt(0).v; 
                  elsif (vt(1).v >= vt(0).v and vt(1).v >= vt(2).v) then 
                     filter_maxV <= vt(1).v; 
                  else
                     filter_maxV <= vt(2).v; 
                  end if;
               
               when CALCBOUNDARY1 =>
                  state <= CALCBOUNDARY2;
                  
                  -- Max pairwise separation equals max minus min. Express
                  -- in bounded coordinate and difference widths; share edge deltas.
                  xMax := to_integer(xSpanReg);
                  cdx10 := detDX10;
                  cdx21 := detDX21;
                  cdx20 := to_signed(vt(2).x,13)-to_signed(vt(0).x,13);
                  cdy10 := detDY10;
                  cdy21 := detDY21;
                  cdy20 := detDY20;
                  -- Sorted y gives inclusive span 1..4096; max x span is 4095.
                  timingArea := ySpanReg * xSpanReg;
                  if (rec_transparency = '1' or rec_texture = '1') then
                     timingInc := shift_left(resize(timingArea,32),2);
                  else
                     timingInc := shift_left(resize(timingArea,32),1);
                  end if;
                  timingIncReg <= timingInc;
                  timingPending <= '1';
                  
                  coreVertex <= 0;
                  vo         <= 0;
                  vp         <= 0;
                  if (vt(1).x <= vt(0).x) then
                     coreVertex <= 1;
                     vo         <= 1;
                     if(vt(2).x <= vt(1).x) then
                        coreVertex <= 2;
                        vp         <= 1;
                     end if;
                  elsif (vt(2).x < vt(0).x) then
                     coreVertex <= 2;
                     vo         <= 1;
                     vp         <= 1;
                  end if;
                  
                  -- Exact determinant; differences fit signed13, products signed26.
                  diffX10 <= detDX10;
                  diffX21 <= detDX21;
                  diffY10 <= detDY10;
                  diffY21 <= detDY21;
                  
                  baseCoord <= to_signed(vt(0).x,13) & x"FFFFF800";
                  
                  dy1 := cdy20;
                  dx1 := edgeDividend(cdx20,cdy20);
                  div1.start     <= '1';
                  div1.dividend  <= dx1;
                  div1.divisor   <= x"000" & dy1;
                  
                  dy2 := cdy10;
                  dx2 := edgeDividend(cdx10,cdy10);
                  div2.start     <= '1';
                  div2.dividend  <= dx2;
                  div2.divisor   <= x"000" & dy2;
                  
                  dy3 := cdy21;
                  dx3 := edgeDividend(cdx21,cdy21);
                  div3.start     <= '1';
                  div3.dividend  <= dx3;
                  div3.divisor   <= x"000" & dy3;
                  
                  -- culling of large polygons
                  cull := '0';
                  if (vt(0).y = vt(2).y)                 then cull := '1'; end if;
                  if xMax >= 16#400# then cull := '1'; end if;
                  if cdy20 >= 16#200# then cull := '1'; end if;
                  
                  if (cull = '1') then
                     div1.start <= '0';
                     div2.start <= '0';
                     div3.start <= '0';
                     if (nextQuad = '1') then 
                        state <= ISSUE;
                     else
                        if (REPRODUCIBLEGPUTIMING = '1') then
                           state <= WAITIMING;
                        else
                           state <= IDLE;
                           done  <= '1';
                        end if;
                     end if;
                  end if;
                  
               
               when CALCBOUNDARY2 =>
                  baseStep     <= div1.quotient;
                  
                  rightFacing <= 0;
                  if (vt(1).y = vt(0).y) then
                     boundCoordUs <= (others => '0');
                     if (vt(1).x > vt(0).x) then rightFacing <= 1; end if;
                  else
                     if (div2.quotient > div1.quotient) then rightFacing <= 1; end if;
                     boundCoordUs <= div2.quotient;
                  end if;
                  
                  if (vt(2).y = vt(1).y) then
                     boundCoordLs <= (others => '0');
                  else
                     boundCoordLs <= div3.quotient;
                  end if;
                  
                  edgeBaseStep <= baseStep;
                  halfProductReg <= halfProduct;
                  edgeVp <= vp_diff;
                  if vo=0 then vo_diff <= 0; else vo_diff <= to_integer(detDY10); end if;
                  if vp=0 then vp_diff <= to_integer(detDY10); else vp_diff <= to_integer(detDY20); end if;
                  
                  
                  base_R <= coreV.r & x"800";
                  base_G <= coreV.g & x"800";
                  base_B <= coreV.b & x"800";
                  base_U <= coreV.u & x"800";
                  base_V <= coreV.v & x"800";
                  
                  denom <= to_integer(detCross);

                  if (div1.done = '1') then
                     if (denom = 0) then
                        if (nextQuad = '1') then 
                           state <= ISSUE;
                        else
                           if (REPRODUCIBLEGPUTIMING = '1') then
                              state <= WAITIMING;
                           else
                              state <= IDLE;
                              done  <= '1';
                           end if;
                        end if;
                     elsif (rec_shading = '1') then
                        state <= CALCCOLOR1;
                     elsif (rec_texture = '1') then
                        state <= CALCTEXTURE1;
                     else
                        state <= PREPAREHALF;
                     end if;
                  end if;
               
               when CALCCOLOR1 =>
                  mulStep <= 0;
                  work_R <= base_R;
                  work_G <= base_G;
                  work_B <= base_B;
                  state   <= CALCCOLOR2;
               
               when CALCCOLOR2 =>
                  mulStep <= mulStep + 1;
                  div1.divisor   <= to_signed(denom, 25);
                  div2.divisor   <= to_signed(denom, 25);
                  div3.divisor   <= to_signed(denom, 25);
                  div4.divisor   <= to_signed(denom, 25);
                  div5.divisor   <= to_signed(denom, 25);
                  div6.divisor   <= to_signed(denom, 25);
                  case (mulStep) is
                     when 0 => gradientDiffClk <= gradientDiff;
                     when 1 => gradientDiffClk <= gradientDiff; div1.dividend <= sharedGradientNumerator;
                     when 2 => gradientDiffClk <= gradientDiff; div2.dividend <= sharedGradientNumerator;  
                     when 3 => gradientDiffClk <= gradientDiff; div3.dividend <= sharedGradientNumerator;
                     when 4 => gradientDiffClk <= gradientDiff; div4.dividend <= sharedGradientNumerator;
                     when 5 => gradientDiffClk <= gradientDiff; div5.dividend <= sharedGradientNumerator;
                     when 6 =>                                                             
                        div6.dividend <= sharedGradientNumerator;
                        state  <= CALCCOLOR3;
                        div1.start     <= '1';
                        div2.start     <= '1';
                        div3.start     <= '1';
                        div4.start     <= '1';
                        div5.start     <= '1';
                        div6.start     <= '1';
                     when others => null;
                  end case;
               
               when CALCCOLOR3 =>
                  dxR <= unsigned(div1.quotient(19 downto 0));
                  dyR <= unsigned(div2.quotient(19 downto 0));
                  dxG <= unsigned(div3.quotient(19 downto 0));
                  dyG <= unsigned(div4.quotient(19 downto 0));
                  dxB <= unsigned(div5.quotient(19 downto 0));
                  dyB <= unsigned(div6.quotient(19 downto 0));
                  mulStep <= 0;
                  if (div1.done = '1') then
                     state <= CALCCOLOR4;
                  end if;
                  
               when CALCCOLOR4 =>
                  mulStep <= mulStep + 1;
                  case (mulStep) is
                     when 0 => mulResult32clk <= mulResult32;
                     when 1 => mulResult32clk <= mulResult32; work_R <= macRR;
                     when 2 => mulResult32clk <= mulResult32; work_G <= macRG;   
                     when 3 => mulResult32clk <= mulResult32; work_B <= macRB;
                     when 4 => mulResult32clk <= mulResult32; work_R <= macRR;
                     when 5 => mulResult32clk <= mulResult32; work_G <= macRG;
                     when 6 =>                                               
                        work_B <= macRB;
                        if (rec_texture = '1') then
                           state <= CALCTEXTURE1;
                        else
                           state <= PREPAREHALF;
                        end if;
                     when others => null;
                  end case;
                  
               when CALCTEXTURE1 =>
                  mulStep <= 0;
                  work_U <= base_U;
                  work_V <= base_V;
                  state   <= CALCTEXTURE2;
                  
               when CALCTEXTURE2 =>
                  mulStep <= mulStep + 1;
                  div1.divisor   <= to_signed(denom, 25);
                  div2.divisor   <= to_signed(denom, 25);
                  div3.divisor   <= to_signed(denom, 25);
                  div4.divisor   <= to_signed(denom, 25);
                  case (mulStep) is
                     when 0 => gradientDiffClk <= gradientDiff;
                     when 1 => gradientDiffClk <= gradientDiff; div1.dividend <= sharedGradientNumerator;
                     when 2 => gradientDiffClk <= gradientDiff; div2.dividend <= sharedGradientNumerator;  
                     when 3 => gradientDiffClk <= gradientDiff; div3.dividend <= sharedGradientNumerator;
                     when 4 =>                                                             
                        div4.dividend <= sharedGradientNumerator;
                        state  <= CALCTEXTURE3;
                        div1.start     <= '1';
                        div2.start     <= '1';
                        div3.start     <= '1';
                        div4.start     <= '1';
                     when others => null;
                  end case;
               
               when CALCTEXTURE3 =>
                  dxU <= unsigned(div1.quotient(19 downto 0));
                  if (unsigned(div1.quotient(31 downto 0)) = 4096) then dxU_4096 <= '1'; else dxU_4096 <= '0'; end if;
                  dyU <= unsigned(div2.quotient(19 downto 0));
                  if (unsigned(div2.quotient(31 downto 0)) = 0) then dyU_zero <= '1'; else dyU_zero <= '0'; end if;
                  dxV <= unsigned(div3.quotient(19 downto 0));
                  if (unsigned(div3.quotient(31 downto 0)) = 0) then dxV_zero <= '1'; else dxV_zero <= '0'; end if;
                  dyV <= unsigned(div4.quotient(19 downto 0));
                  if (unsigned(div4.quotient(31 downto 0)) = 4096) then dyV_4096 <= '1'; else dyV_4096 <= '0'; end if;
                  mulStep <= 0;
                  if (div1.done = '1') then
                     state <= CALCTEXTURE4;
                  end if;
                  
               when CALCTEXTURE4 =>
                  mulStep <= mulStep + 1;
                  case (mulStep) is
                     when 0 => mulResult32clk <= mulResult32;
                     when 1 => mulResult32clk <= mulResult32; work_U <= macRU;
                     when 2 => mulResult32clk <= mulResult32; work_V <= macRV;   
                     when 3 => mulResult32clk <= mulResult32; work_U <= macRU;
                     when 4 =>                                               
                        work_V <= macRV;
                        state <= PREPAREHALF;
                     when others => null;
                  end case;
                  
               when PREPAREHALF =>
                  state <= PREPARELINE;
                  if (firsthalf = '1') then
                     halfProductReg <= halfProduct;
                     if rec_shading = '1' then
                        base_R <= work_R;
                        base_G <= work_G;
                        base_B <= work_B;
                     end if;
                     if rec_texture = '1' then
                        base_U <= work_U;
                        base_V <= work_V;
                     end if;
                     firsthalf  <= '0';
                     secondhalf <= '1';
                     yCoord     <= voV.y;
                     yBound     <= voOther.y;
                     lineBoundX <= halfStart;
                     lineBaseX <= halfCoord;
                     decMode    <= vo;
                     if (vo = 1) then
                        state <= PREPAREDECMODE;
                     end if;
                  else
                     secondhalf <= '0';
                     yCoord     <= vpV.y;
                     yBound     <= vpOther.y;
                     lineBoundX <= halfStart;
                     lineBaseX <= halfCoord;
                     decMode    <= vp;
                     if (vp = 1) then
                        state <= PREPAREDECMODE;
                     end if;
                  end if;
                  
                  filter_on <= '0';
                  if (textureFilter = "01") then -- always on
                     filter_on <= '1';
                  elsif (textureFilter = "10" and rec_dithering = '1' and drawmode_dithering = '1') then -- dithered
                     filter_on <= '1';
                  elsif (textureFilter = "11" and rec_dithering = '1' and drawmode_dithering = '1' and rec_shading = '1') then -- dith + shaded
                     filter_on <= '1';
                  end if;
                  
                  if (textureFilter2DOff = '1' and dyU_zero = '1' and dxV_zero = '1') then
                     if (dxU_4096 = '1' or dyV_4096 = '1') then
                        filter_on <= '0';
                     end if;
                  end if;
                  
               when PREPAREDECMODE =>
                  state  <= PREPARELINE;
                  yCoord <= yCoord - 1;
                  lineBaseX <= lineBaseNext;
                  lineBoundX <= lineBoundNext;
                  
               when PREPARELINE =>
                  if (xStart(43 downto 32) < 0) then
                     xPos  <= (others => '0');
                  else
                     xPos  <= xStart(43 downto 32);
                  end if;
                  yPos  <= to_signed(yCoord, 11);
                  xStop <= xEnd(43 downto 32);
                  if (xStart(43 downto 32) < 0 and xEnd(43 downto 32) > 1023) then
                     xSize <= to_unsigned(1024, 11);
                  elsif (xStart(43 downto 32) >= 0 and xEnd(43 downto 32) > 1023) then
                     xSize <= to_unsigned(1024, 11) - unsigned(xStart(41 downto 32));
                  else 
                     xSize <= ('0' & (unsigned(xEnd(41 downto 32)) - unsigned(xStart(41 downto 32)))) + 1;
                  end if;
               
                  if (rec_transparency = '1' or DrawPixelsMask = '1') then
                     if (firstPixel = '1') then
                        state <= REQUESTFIRST;
                     else
                        state <= REQUESTLINE;
                     end if;
                  else
                     state <= PROCPIXELS;
                  end if;
                  
-- check required to prevent simulation errors for multiplying negative value with unsigned
-- synthesis translate_off
                  if (yCoord >= 0) then
-- synthesis translate_on
                  if (rec_shading = '1') then
                        work_R <= macRR;
                        work_G <= macRG;
                        work_B <= macRB;

                  else
                     work_R <= base_R;
                     work_G <= base_G;
                     work_B <= base_B;
                  end if;
                  
                  if (rec_texture = '1') then
                        work_U <= macRU;
                        work_V <= macRV;

                  else
                     work_U <= base_U;
                     work_V <= base_V;
                  end if;
-- synthesis translate_off
                  end if;
-- synthesis translate_on
                  
                  
                  stop := '0';
                  skip := '0';
                  
                  if (xStart(43 downto 32) = xEnd(43 downto 32)) then
                     skip := '1';
                  end if;
                  
                  if (to_integer(xStart(43 downto 32)) > drawingAreaRight) then
                     skip := '1';
                  end if;                  
                  
                  if (xEnd(43 downto 32) <= 0) then
                     skip := '1';
                  end if;
                  
                  if (interlacedDrawing = '1' and (activeLineLSB = to_signed(yCoord, 12)(0))) then
                     skip := '1';
                  end if;
                  
                  if (decMode = 1) then
                     if (to_signed(yCoord, 11) < to_integer(drawingAreaTop))    then stop := '1'; end if;
                     if (to_signed(yCoord, 11) > to_integer(drawingAreaBottom)) then skip := '1'; end if;
                  else
                     if (to_signed(yCoord, 11) > to_integer(drawingAreaBottom)) then stop := '1'; end if;
                     if (to_signed(yCoord, 11) < to_integer(drawingAreaTop))    then skip := '1'; end if;
                  end if;
                  
                  if (skip = '1') then
                     state  <= PREPARELINE;
                     rowR <= rowMacR;
                     rowG <= rowMacG;
                     rowB <= rowMacB;
                     rowU <= rowMacU;
                     rowV <= rowMacV;
                     if (decMode = 1) then
                        yCoord <= yCoord - 1;
                        lineBaseX <= lineBaseNext;
                  lineBoundX <= lineBoundNext;
                     else
                        yCoord <= yCoord + 1;
                        lineBaseX <= lineBaseNext;
                  lineBoundX <= lineBoundNext;
                     end if;
                  end if;
                  
                  if (decMode = 1) then
                     if (yCoord < yBound) then stop := '1'; end if;
                  else
                     if (yCoord >= yBound) then stop := '1'; end if;
                  end if;
                  
                  if (stop = '1') then
                     if (secondhalf = '1') then
                        state <= PREPAREHALF;
                     else
                        if (nextQuad = '1') then 
                           state <= ISSUE;
                        else
                           if (REPRODUCIBLEGPUTIMING = '1') then
                              state <= WAITIMING;
                           else
                              state <= IDLE;
                              done  <= '1';
                           end if;
                        end if;
                     end if;
                  end if;
                       
                when REQUESTFIRST =>
                  if (pipeline_busy = '0' and fifoOut_idle = '1') then
                     state <= REQUESTLINE;
                  end if;
                       
               when REQUESTLINE =>
                  if (pipeline_stall = '0' and requestVRAMIdle = '1') then
                     state  <= READWAIT;
                  end if;
                  
               when READWAIT => null; -- handled outside due to ce
               
               when PROCPIXELS =>
                  if (pipeline_stall = '0' and (firstPixel = '0' or pipeline_busy = '0')) then
                     firstPixel <= '0';
                     
                     xPos  <= xPos + 1;
                     
                     if (rec_shading = '1') then
                        work_R <= macRR;
                        work_G <= macRG;
                        work_B <= macRB;
                     end if;
                     
                     if (rec_texture = '1') then
                        work_U <= macRU;
                        work_V <= macRV;
                     end if;
                     
                     if (xPos + 1 >= xStop) then
                        if (decMode = 1) then
                           yCoord <= yCoord - 1;
                           lineBaseX <= lineBaseNext;
                  lineBoundX <= lineBoundNext;
                           state  <= PREPARELINE;
                        else
                           yCoord <= yCoord + 1;
                           lineBaseX <= lineBaseNext;
                  lineBoundX <= lineBoundNext;
                           state  <= PREPARELINE;
                        end if;
                     end if; 
                     
                     if (xPos >= to_integer(drawingAreaLeft) and xPos <= to_integer(drawingAreaRight)) then
                        pipeline_new         <= '1';
                        pipeline_texture     <= rec_texture;
                        pipeline_transparent <= rec_transparency;
                        pipeline_rawTexture  <= rec_rawTexture;
                        pipeline_dithering   <= rec_dithering;
                        pipeline_x           <= unsigned(xPos(9 downto 0));
                        pipeline_y           <= '0' & unsigned(yPos(8 downto 0));
                        pipeline_cr          <= work_R(19 downto 12);
                        pipeline_cg          <= work_G(19 downto 12);
                        pipeline_cb          <= work_B(19 downto 12);
                        pipeline_u           <= work_U(19 downto 12);
                        pipeline_v           <= work_V(19 downto 12);
                        pipeline_u11         <= work_U(19 downto 12);
                        pipeline_v11         <= work_V(19 downto 12);
                        pipeline_uAcc        <= work_U(11 downto 4);
                        pipeline_vAcc        <= work_V(11 downto 4);
                        
                        if (filter_on = '1') then
                           pipeline_filter      <= '1';
                           
                           uFilter := resize(work_U(19 downto 10), 11) + filterStrength; 
                           vFilter := resize(work_V(19 downto 10), 11) + filterStrength;
                           if (uFilter(10 downto 2) <= ('0' & filter_maxU)) then pipeline_u11 <= uFilter(9 downto 2); end if;
                           if (vFilter(10 downto 2) <= ('0' & filter_maxV)) then pipeline_v11 <= vFilter(9 downto 2); end if;
                        end if;
                        
                     end if;
                  end if;
                      
               when WAITIMING =>
                  if (clk2xIndex = '0' and drawTiming + 4 >= effectiveTarget) then
                     state <= IDLE;
                     done  <= '1';
                  end if;
                      
            end case;
         
         end if;

      end if;
   end process;

   -- build #102 debug taps: expose fifo_data + pulse when textPalY would become 507.
   -- rec_textPalY <= "0" & fifo_data(30:22) when state=REQUESTTEXTURE, fifo_Valid='1', rec_index=0.
   -- Pulse asserts when those conditions are true AND fifo_data(30:22) = 0x1FB (= 507).
   dbg_b102_fifodata <= fifo_data;
   dbg_b102_y507_pulse <= '1' when (state = REQUESTTEXTURE
                                    and fifo_Valid = '1'
                                    and rec_index = 0
                                    and fifo_data(30 downto 22) = "111111011")
                         else '0';

end architecture;


