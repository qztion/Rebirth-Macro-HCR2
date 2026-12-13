function _requestTextInput(translationKey)
    local promptResult = gg.prompt({L(translationKey)}, {""}, {"text"})
    if not promptResult then
        return nil, false
    end
    local inputText = promptResult[1]
    if type(inputText) ~= "string" or inputText == "" then
        return nil, true
    end
    return inputText, true
end

function _showCopyableResult(dialogTitle, resultText)
    local selectedButton = gg.alert(dialogTitle .. "\n\n" .. resultText, L("Copy"), L("Back Debug Menu"))
    if selectedButton == 1 then
        gg.copyText(resultText)
        gg.toast(L("Copied!"))
    end
end
