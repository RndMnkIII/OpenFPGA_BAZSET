# BAZSET arcade site

The public static site is in `docs/index.html`, `arcade.css`, `arcade.js` and `assets/`. The site works without external scripts and shows the catalogue even with JavaScript disabled. The reset-free search and status filters use local JavaScript.

GitHub Pages configuration: Settings → Pages → Deploy from a branch → main → /docs → Save. The website is enabled and live at https://bazset.github.io/OpenFPGA_BAZSET/. All core downloads and detailed readmes link to the GitHub repository. Keep the dashboard, website cards, game status/versions, guide, documentation and release packages in sync when adding cores. Do not include private footage or ROMs.


Catalogue maintenance: after adding a project or changing its status, run `python tools/sort_arcade_catalogue.py` from the repository root. Released games appear first A-Z, followed by development/experimental games A-Z, with the GitHub README, compatibility dashboard and website in sync. Update `docs/COMPATIBILITY.md` with the actual current release and feature/ROM information on each relevant change. Run with `--check` before publishing; this checks that the dashboard includes every project, has the correct release classification and matches the A-Z catalogue order. Keep the prominent Arcade Collection link in the README hero.
