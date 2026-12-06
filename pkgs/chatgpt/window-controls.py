"""Exact, reviewed main-module patches for optional Linux window controls."""


def patch(text):
    changes = [
        # Reviewed 26.1201.41126 startup and fallback visibility decisions.
        ('!$.isBackgroundLaunch,hasActiveComputerUseTurn',
         '!($.isBackgroundLaunch||codexNixStartHidden),hasActiveComputerUseTurn', 1),
        ('"startup"===e&&$.isBackgroundLaunch?',
         '"startup"===e&&($.isBackgroundLaunch||codexNixStartHidden)?', 1),
        ('$.isBackgroundLaunch||tF(!ti)',
         '($.isBackgroundLaunch||codexNixStartHidden)||tF(!ti)', 1),
        ('||ti||$.isBackgroundLaunch||',
         '||ti||($.isBackgroundLaunch||codexNixStartHidden)||', 1),
        ('background:$.isBackgroundLaunch,restoreLastRoute',
         'background:($.isBackgroundLaunch||codexNixStartHidden),restoreLastRoute', 1),
        ('ri===tM||$.isBackgroundLaunch||',
         'ri===tM||($.isBackgroundLaunch||codexNixStartHidden)||', 1),
    ]
    if 'codexNixStartHidden' in text or 'codexNixDisableMini' in text:
        raise ValueError('Window controls already patched')
    for old, new, count in changes:
        if text.count(old) != count:
            raise ValueError(f'Upstream window lifecycle changed; review patch: {old}')
        text = text.replace(old, new)
    return 'const codexNixStartHidden=process.env.CHATGPT_START_MINIMIZED===`1`;\n' + text
