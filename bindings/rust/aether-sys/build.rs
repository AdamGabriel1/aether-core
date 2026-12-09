use std::env;
use std::path::PathBuf;

fn main() {
    let lib_dir = env::var("AETHER_LIB")
        .ok()
        .and_then(|p| PathBuf::from(p).parent().map(|p| p.to_path_buf()))
        .unwrap_or_else(|| {
            let manifest = PathBuf::from(env::var("CARGO_MANIFEST_DIR").unwrap());
            manifest
                .parent().unwrap()
                .parent().unwrap()
                .parent().unwrap()
                .join("build")
        });
    println!("cargo:rustc-link-search=native={}", lib_dir.display());
    println!("cargo:rustc-link-lib=dylib=aether");
}
