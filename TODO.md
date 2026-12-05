# TODO / stubs
- Bundle Readex Pro as an asset for fully offline fonts (google_fonts fetches at runtime for now).
- google_fonts pinned to ^8 (v9 depends on the new `material_ui` package, whose TextTheme is incompatible with Flutter 3.47's).
- hive_ce_flutter pinned < 2.5 (2.5+ compiles C via native hooks on Windows hosts, which needs MSVC).
- Later: home-screen widget, weekly AI summary.
