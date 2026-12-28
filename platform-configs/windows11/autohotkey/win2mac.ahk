;capslock::
;KeyWait, capslock
;if A_TimeSinceThisHotkey >= 500 ; in milliseconds.
;SetCapsLockState % !GetKeyState("CapsLock", "T")
;else
;Send, {vk15sc1F2}
;return

Lshift::Return
<+Space::SendInput "{vk15}"

$!x::^x
$!c::^c
$!v::^v
$!s::^s
$!a::^a
$!z::^z
$!+z::^y
$!w::^w
$!f::^f
$!+f::^+f
$!h::^h
$!+h::^+h
$!n::^n
$!q::SendInput "!{f4}"
$!r::SendInput "^{f5}"

$!Left::SendInput "{Home}"
$!+Left::SendInput "{Home}"
$!Right::SendInput "{End}"
$!+Right::SendInput "+{End}"