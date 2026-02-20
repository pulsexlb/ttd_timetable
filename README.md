# ttd_timetable

A openttd vehicle timetable viewer.

## Quick Started
### Install dependencies for your system
You need to install lzma support for your system. also install rust and flutter.
If you're using nixos, you can enable nix-shell.

### Build and generate rust
Once you installed rust, you can run
```bash
cargo install flutter_rust_bridge_codegen
flutter_rust_bridge_codegen generate
```
to generate the rusty flutter code.

and build the rust project by
```bash
cd rust
cargo build
```

### Run the app
Once you built the rust project, you can run the app by
```bash
flutter run
```
