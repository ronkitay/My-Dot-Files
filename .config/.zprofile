# Key remapping: § -> ` (Sequoia hidutil requires GUI session context to apply)
({ echo "$(date): applying key remapping"; /usr/bin/hidutil property --set '{"UserKeyMapping":[{"HIDKeyboardModifierMappingSrc":0x700000064,"HIDKeyboardModifierMappingDst":0x700000035}]}'; } >> ~/Library/Logs/keymapping.log 2>&1 &)
