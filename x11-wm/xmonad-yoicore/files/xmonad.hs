-- yoiCore: xmonad with a panel (xmobar), a place for the icons of programs
-- (trayer) and room for both. To change it, copy this file to
-- ~/.config/xmonad/xmonad.hs and press Alt+Q.
import XMonad
import XMonad.Hooks.StatusBar
import XMonad.Hooks.StatusBar.PP
import XMonad.Util.SpawnOnce

main :: IO ()
main = xmonad $ withEasySB bar defToggleStrutsKey def { startupHook = spawnOnce tray }

bar :: StatusBarConfig
bar = statusBarProp "xmobar /etc/xdg/xmobar/xmobarrc" (pure xmobarPP { ppTitle = xmobarStrip . shorten 80 })

-- The right tenth of the top of the screen, which xmobar leaves free.
tray :: String
tray = "trayer-srg --edge top --align right --widthtype percent --width 10"
    ++ " --heighttype pixel --height 24 --SetDockType true --SetPartialStrut true"
    ++ " --expand true --monitor primary --transparent true --alpha 0 --tint 0x000000"
