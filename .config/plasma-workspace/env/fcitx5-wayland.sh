# fcitx5 on KDE Plasma Wayland: XWayland アプリ用に XMODIFIERS のみ設定
# GTK_IM_MODULE / QT_IM_MODULE は Wayland text-input を使うため設定しない
unset GTK_IM_MODULE QT_IM_MODULE CLUTTER_IM_MODULE SDL_IM_MODULE
export XMODIFIERS=@im=fcitx
