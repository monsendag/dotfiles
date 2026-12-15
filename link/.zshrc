export DOTFILES="$HOME/.dotfiles"

# Add binaries into the path
export PATH="$DOTFILES/bin:$HOME/.local/bin:$PATH";

# source zshrc
source "$DOTFILES/zshrc/main.zsh";
