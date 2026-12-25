// SPDX-License-Identifier: LicenseRef-MITNC-1.0
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';

const BASE = 'Cream-Chocolate';
const THEMES = [BASE, `${BASE}-Dark`];
const USER_THEMES = 'user-theme@gnome-shell-extensions.gcampax.github.com';
const THEME_SCHEMA = 'org.gnome.shell.extensions.user-theme';

function shellSettings() {
    const defaults = Gio.SettingsSchemaSource.get_default();
    for (const directory of [GLib.get_user_data_dir(), ...GLib.get_system_data_dirs()]) {
        const schemas = GLib.build_filenamev([directory, 'gnome-shell', 'extensions', USER_THEMES, 'schemas']);
        if (!GLib.file_test(GLib.build_filenamev([schemas, 'gschemas.compiled']), GLib.FileTest.EXISTS))
            continue;
        const source = Gio.SettingsSchemaSource.new_from_directory(schemas, defaults, false);
        const schema = source.lookup(THEME_SCHEMA, false);
        if (schema)
            return new Gio.Settings({settings_schema: schema});
    }

    const schema = defaults.lookup(THEME_SCHEMA, true);
    return schema ? new Gio.Settings({settings_schema: schema}) : null;
}

function updateTheme(settings, key, theme) {
    const current = settings?.get_string(key);
    if (THEMES.includes(current) && current !== theme)
        settings.set_string(key, theme);
}

const desktop = new Gio.Settings({schema_id: 'org.gnome.desktop.interface'});
const shell = shellSettings();
function sync() {
    const scheme = desktop.get_string('color-scheme');
    const theme = scheme === 'prefer-dark' ? THEMES[1] : THEMES[0];
    updateTheme(shell, 'name', theme);
    updateTheme(desktop, 'gtk-theme', theme);
}

desktop.connect('changed::color-scheme', sync);
sync();
new GLib.MainLoop(null, false).run();
