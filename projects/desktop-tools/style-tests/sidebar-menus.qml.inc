                function runMenuChecks() {
                    panel.closeMenus();
                    if (!root.kirakiraMenus) return;
                    controlCenterPopup.visible = true;
                    wait(50);
                    controlKeys.keyClick(Qt.Key_Escape);
                    wait(50);
                    equal(controlCenterPopup.visible, false);
                    audioPopup.visible = true;
                    wait(50);
                    audioKeys.keyClick(Qt.Key_Escape);
                    wait(50);
                    equal(audioPopup.visible, false);
                    const item = {title:"Fixture", menu:{children:[
                        {text:"Open", enabled:true, isSeparator:false, hasChildren:false},
                        {text:"Disabled", enabled:false, isSeparator:false, hasChildren:false},
                        {text:"Close", enabled:true, isSeparator:false, hasChildren:false}
                    ]}};
                    panel.showTray(item, 10);
                    wait(80);
                    equal(trayPopup.visible, true);
                    equal(trayEntries.count, 3);
                    trayEntries.currentIndex = 0;
                    trayKeys.keyClick(Qt.Key_Down);
                    equal(trayEntries.currentIndex, 2);
                    trayKeys.keyClick(Qt.Key_Escape);
                    wait(50);
                    equal(trayPopup.visible, false);
                }
