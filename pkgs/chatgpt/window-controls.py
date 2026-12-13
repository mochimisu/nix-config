"""Exact, reviewed main-module patches for optional Linux window controls."""


def patch(text):
    changes = [
        # Reviewed 26.1209.41427 startup and fallback visibility decisions.
        ('!q.isBackgroundLaunch,hasActiveComputerUseTurn',
         '!(q.isBackgroundLaunch||codexNixStartHidden),hasActiveComputerUseTurn', 1),
        ('"startup"===e&&q.isBackgroundLaunch?',
         '"startup"===e&&(q.isBackgroundLaunch||codexNixStartHidden)?', 1),
        ('q.isBackgroundLaunch||tW(!ts)',
         '(q.isBackgroundLaunch||codexNixStartHidden)||tW(!ts)', 1),
        ('||ts||q.isBackgroundLaunch||',
         '||ts||(q.isBackgroundLaunch||codexNixStartHidden)||', 1),
        ('background:q.isBackgroundLaunch,restoreLastRoute',
         'background:(q.isBackgroundLaunch||codexNixStartHidden),restoreLastRoute', 1),
        ('rc===tL||q.isBackgroundLaunch||',
         'rc===tL||(q.isBackgroundLaunch||codexNixStartHidden)||', 1),
    ]
    if 'codexNixStartHidden' in text or 'codexNixDisableMini' in text:
        raise ValueError('Window controls already patched')
    for old, new, count in changes:
        if text.count(old) != count:
            raise ValueError(f'Upstream window lifecycle changed; review patch: {old}')
        text = text.replace(old, new)
    return 'const codexNixStartHidden=process.env.CHATGPT_START_MINIMIZED===`1`;\n' + text
