# OSX-only stuff. Abort if not OSX.
[[ "$OSTYPE" =~ ^darwin ]] || return 0

# Install Homebrew.
if [[ ! "$(type -P brew)" ]]; then
  e_header "Installing Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/master/install.sh)"
fi

# Install Homebrew recipes.
if [[ "$(type -P brew)" ]]; then
  recipes=(
  zsh-completions
  neovim
  starship
  git
  git-extras
  zsh
  atuin
  zoxide
  tree
  fzf
  ripgrep
  eza
  )

  list="$(to_install "${recipes[*]}" "$(brew list --formula)")"
  if [[ "$list" ]]; then
    e_header "Installing Homebrew recipes: $list"
    brew install $list
  fi
fi

# Keyboard: repeat characters instead of showing the accent menu.
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

# Display: disable font smoothing.
defaults -currentHost write -g AppleFontSmoothing -int 0

# Finder: show hidden files
defaults write com.apple.finder AppleShowAllFiles -bool true
# Finder: open new windows in Applications.
defaults write com.apple.finder NewWindowTarget -string "PfLo"
defaults write com.apple.finder NewWindowTargetPath -string "file:///Applications/"
# Finder: remove items from the Trash after 30 days.
defaults write com.apple.finder FXRemoveOldTrashItems -bool true
# Finder: clear recent folders and hide recent tags.
defaults write com.apple.finder FXRecentFolders -array
defaults write com.apple.finder ShowRecentTags -bool false

# Finder: use list view without grouping, sorting folders first.
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"
defaults write com.apple.finder FXArrangeGroupViewBy -string "None"
defaults write com.apple.finder _FXSortFoldersFirst -bool true
# Finder: set the preferred icon size to 256 pixels.
defaults write com.apple.finder FXPreferredIconSize -int 256

# Dock: hide recent applications while allowing running apps that are not pinned.
defaults write com.apple.dock show-recents -bool false
defaults write com.apple.dock static-only -bool false

# TextEdit: use plain text by default.
defaults write com.apple.TextEdit RichText -int 0
# TextEdit: use Hack Regular at 22 points for fixed-pitch and plain-text fonts.
defaults write com.apple.TextEdit NSFixedPitchFont -string "Hack Regular"
defaults write com.apple.TextEdit NSFixedPitchFontSize -int 22
defaults write com.apple.TextEdit PlainTextFont -string "Hack Regular"
defaults write com.apple.TextEdit PlainTextFontSize -int 22
# TextEdit: disable automatic capitalization.
defaults write com.apple.TextEdit NSAutomaticCapitalizationEnabled -bool false
