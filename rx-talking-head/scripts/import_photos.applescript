on run filePaths
    set importFiles to {}
    repeat with filePath in filePaths
        set end of importFiles to POSIX file (contents of filePath) as alias
    end repeat
    tell application "Photos"
        set importedItems to import importFiles skip check duplicates false
        set importedIDs to {}
        repeat with mediaItem in importedItems
            set end of importedIDs to id of mediaItem
        end repeat
        return importedIDs
    end tell
end run
