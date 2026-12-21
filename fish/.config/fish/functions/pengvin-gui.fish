function pengvin-gui
    env RUSTUP_HOME=$HOME/victorylinux/.toolchain/rustup CARGO_HOME=$HOME/victorylinux/.toolchain/cargo PATH="$HOME/victorylinux/.toolchain/cargo/bin:$PATH" ~/.local/share/PengVIn/current/pengvin gui $argv
end
