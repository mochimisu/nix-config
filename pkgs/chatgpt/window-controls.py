"""Exact, reviewed main-module patches for optional Linux window controls."""


def patch(text):
    changes = [
        # 26.1215.41732 creates the initial window in the background.
        # Keep the native reveal callback available for interactive reopens.
        ('shouldShowPrimaryWindow:()=>V.shouldShowPrimaryWindow,',
         'shouldShowPrimaryWindow:()=>!codexNixStartHidden&&V.shouldShowPrimaryWindow,', 1),
        ('"startup"===e&&V.isBackgroundLaunch?',
         '"startup"===e&&(V.isBackgroundLaunch||codexNixStartHidden)?', 1),
        ('tT(!to),V.onInteractiveLaunch=tT,',
         '!codexNixStartHidden&&tT(!to),V.onInteractiveLaunch=(...args)=>{'
         'codexNixStartHidden=false;return tT(...args)},', 1),
        ('!to&&V.shouldShowPrimaryWindow&&',
         '!to&&!codexNixStartHidden&&V.shouldShowPrimaryWindow&&', 1),
        ('background:!V.shouldShowPrimaryWindow,restoreLastRoute',
         'background:codexNixStartHidden||!V.shouldShowPrimaryWindow,restoreLastRoute', 1),
        ('V.shouldShowPrimaryWindow&&tl(tG,!to)',
         '!codexNixStartHidden&&V.shouldShowPrimaryWindow&&tl(tG,!to)', 1),
    ]
    if 'codexNixStartHidden' in text or 'codexNixDisableMini' in text:
        raise ValueError('Window controls already patched')
    for old, new, count in changes:
        if text.count(old) != count:
            raise ValueError(f'Upstream window lifecycle changed; review patch: {old}')
        text = text.replace(old, new)
    return 'let codexNixStartHidden=process.env.CHATGPT_START_MINIMIZED===`1`;\n' + text
