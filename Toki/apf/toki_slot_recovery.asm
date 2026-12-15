architecture chip32.vm

constant rom_bytes = 0x002D0200
constant rom_bytes_left = rom_bytes-4
constant debug_count_mask = 0xFFFFFF00
constant rom_count = 0x2D020000
constant first_word_count = 0x00000400
constant debug_status = 0x10000000
constant command = 0xF8000000
constant slot_id = 0xF8000020
constant slot_length = 0xF8000024
constant slot_request = 0x434D0082
constant complete_mask = 0xFFFF0000
constant complete_tag = 0x4F4B0000
constant attempts = 256

                jp vm_error

start:
                ld r0,#0
                core r0
                ld r10,#0
                ld r7,#0xE1010000
                ld r0,#0
                open r0,r5
                jp nz,failed
                ld r7,#0xE1020000
                cmp r5,#rom_bytes
                jp nz,failed

                // Enter the APF slot-request transaction with the validated file size.
                ld r4,#slot_id
                ld r0,#0
                pmpw r4,r0
                ld r4,#slot_length
                pmpw r4,r5
                ld r4,#command
                ld r0,#slot_request
                pmpw r4,r0
                ld r6,#attempts
                ld r7,#0xE1030000
command_poll:
                pmpr r4,r10
                ld r1,r10
                and r1,#complete_mask
                cmp r1,#complete_tag
                jp z,command_complete
                sub r6,#1
                jp nz,command_poll
                jp failed

command_complete:
                and r10,#0xFFFF
                cmp r10,#1
                jp z,first_word
                cmp r10,#0
                jp nz,failed

first_word:
                // A denied repeat may follow an admission. Prove the gate is
                // open with one real word from the selected ROM before streaming.
                ld r7,#0xE1040000
                ld r1,#0
                ld r0,#4
                copy r1,r0
                jp nz,failed
                ld r4,#debug_status
                ld r6,#attempts
                ld r7,#0xE1050000
first_word_poll:
                pmpr r4,r8
                and r8,#debug_count_mask
                cmp r8,#first_word_count
                jp z,remaining_words
                sub r6,#1
                jp nz,first_word_poll
                jp failed

remaining_words:
                ld r7,#0xE1060000
                ld r0,#4
                seek r0
                jp nz,failed
                ld r1,#4
                ld r0,#rom_bytes_left
                copy r1,r0
                jp nz,failed
                close

                ld r4,#debug_status
                ld r6,#attempts
                ld r7,#0xE1070000
final_count_poll:
                pmpr r4,r8
                and r8,#debug_count_mask
                cmp r8,#rom_count
                jp z,finish
                sub r6,#1
                jp nz,final_count_poll
                jp failed

finish:
                ld r0,#1
                loadf r0
                ld r0,#0x4002
                host r0,r0
                exit 0

failed:
                and r10,#0xFFFF
                or r10,r7
                hex.l r10
                ld r0,#newline
                printf r0
                exit 1

vm_error:
                err r8,r9
                and r8,#0xFF
                asl r8,#16
                and r9,#0xFFFF
                or r8,r9
                or r8,#0xE2000000
                hex.l r8
                ld r0,#newline
                printf r0
                exit 1

newline:
                db 10,0
