on go(arg)
	set s to quoted form of "__DIR__/ocr.sh"
	if arg is not "" then set s to s & " " & quoted form of arg
	try
		set r to do shell script "/bin/bash " & s without altering line endings
	on error e
		set r to "FAIL"
	end try
	if r starts with "OK" then
		display notification (text 4 thru -1 of r) with title "Tibetan text copied"
		delay 1
	else if r starts with "CANCEL" then
		return
	else if r starts with "NOPERM" then
		display dialog "Allow OCR Tibetan to see the screen: System Settings → Privacy & Security → Screen & System Audio Recording. Then open it again." buttons {"OK"} default button 1 with title "OCR Tibetan"
	else if r starts with "NONODE" then
		display dialog "OCR Tibetan can’t find Node on this Mac. Install Node from nodejs.org, then run install.sh again." buttons {"OK"} default button 1 with title "OCR Tibetan"
	else if r starts with "NOTEXT" then
		display notification "Drag a box just around the text and try again." with title "No Tibetan text found"
		delay 1
	else
		display notification "Something went wrong. Try again." with title "OCR Tibetan"
		delay 1
	end if
end go
on run
	go("")
end run
on open fs
	repeat with f in fs
		go(POSIX path of f)
	end repeat
end open
