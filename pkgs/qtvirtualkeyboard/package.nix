pkgs: {
  layout,
  maxWidth,
}:
pkgs.qt6.qtvirtualkeyboard.overrideAttrs (old: {
  postInstall =
    (old.postInstall or "")
    + ''
      substituteInPlace "$out/lib/qt-6/qml/QtQuick/VirtualKeyboard/InputPanel.qml" \
        --replace-fail '        anchors.left: parent.left' '        width: Math.min(parent.width, ${toString maxWidth})' \
        --replace-fail '        anchors.right: parent.right' '        anchors.horizontalCenter: parent.horizontalCenter'
      perl -0pi -e 's/        anchors\.left: parent\.left\n        anchors\.right: parent\.right\n        anchors\.bottom: parent\.bottom/        width: Math.min(parent.width, ${toString maxWidth})\n        anchors.horizontalCenter: parent.horizontalCenter\n        anchors.bottom: parent.bottom/' \
        "$out/lib/qt-6/qml/QtQuick/VirtualKeyboard/Components/Keyboard.qml"
      perl -0pi -e 's/(                anchors\.bottomMargin: Math\.round\(style\.keyboardRelativeBottomMargin \* parent\.height\)\n)/$1\n                Binding {\n                    target: keyboardLayoutLoader.item\n                    property: "width"\n                    value: keyboardLayoutLoader.width\n                    when: keyboardLayoutLoader.item !== null\n                    restoreMode: Binding.RestoreNone\n                }\n\n                Binding {\n                    target: keyboardLayoutLoader.item\n                    property: "height"\n                    value: keyboardLayoutLoader.height\n                    when: keyboardLayoutLoader.item !== null\n                    restoreMode: Binding.RestoreNone\n                }\n/' \
        "$out/lib/qt-6/qml/QtQuick/VirtualKeyboard/Components/Keyboard.qml"
      substituteInPlace "$out/lib/qt-6/qml/QtQuick/VirtualKeyboard/Components/BaseKey.qml" \
        --replace-fail '    Layout.minimumWidth: keyPanel.implicitWidth' '    Layout.minimumWidth: 0'
      perl -0pi -e 's|    function updateLayout\(\) \{\n        var newLayout\n        newLayout = findLayout\(locale, layoutType\)\n        if \(!newLayout\.length\) \{\n            newLayout = findLayout\(locale, "main"\)\n        \}\n        layout = newLayout\n        inputLocale = locale\n        updateInputMethod\(\)\n    \}|    function updateLayout() {\n        layout = "file://${layout}"\n        console.warn("SDDM QtVK layout forced to " + layout)\n        inputLocale = "en_US"\n        updateInputMethod()\n    }|' \
        "$out/lib/qt-6/qml/QtQuick/VirtualKeyboard/Components/Keyboard.qml"
      find "$out/lib/qt-6/qml/QtQuick/VirtualKeyboard" -name qmldir -print0 \
        | xargs -0 sed -i '/^prefer :\/qt-project\.org\/imports\/QtQuick\/VirtualKeyboard/d'
    '';
})
