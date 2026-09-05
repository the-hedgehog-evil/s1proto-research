	cpu 68000
zeroOffsetOptimization = 0
	include "REDACTED_LOCAL_PATH"
	org $0
	binclude "REDACTED_LOCAL_PATH",$0,$10
	org $10
	dc.b $12,$34
	org $12
	binclude "REDACTED_LOCAL_PATH",$12,$1ee
	end
