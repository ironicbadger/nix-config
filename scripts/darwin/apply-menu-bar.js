// Run with osascript -l JavaScript as the desktop user.
ObjC.import("Foundation");

function run(argv) {
    const [path, ...options] = argv;
    const data = $.NSData.dataWithContentsOfFile(path);
    if (!ObjC.unwrap(data)) throw new Error("Cannot read menu-bar preferences: " + path);
    const snapshot = $.NSPropertyListSerialization.propertyListWithDataOptionsFormatError(
        data, $.NSPropertyListMutableContainers, null, null);
    if (!ObjC.unwrap(snapshot)) throw new Error("Cannot read menu-bar preferences: " + path);

    // Aquilo's Thaw layout lists Sensors as visible, but its iStat profile disables it.
    if (options.includes("--show-sensors")) {
        const sensors = snapshot.objectForKey("com.bjango.istatmenus.menubar.7")
            .valueForKeyPath("Profiles.Settings.default.Sensors.Menubar");
        sensors.setObjectForKey($.NSNumber.numberWithInt(1), "Enabled");
    }

    const pending = [];
    for (const domain of ObjC.deepUnwrap(snapshot.allKeys)) {
        const defaults = $.NSUserDefaults.alloc.initWithSuiteName(domain);
        const desired = snapshot.objectForKey(domain);
        const keys = ObjC.deepUnwrap(desired.allKeys).filter(key =>
            !desired.objectForKey(key).isEqual(defaults.objectForKey(key)));
        if (keys.length) pending.push({domain, defaults, desired, keys});
    }
    if (!pending.length) return "Menu-bar preferences match.";
    if (options.includes("--check")) {
        throw new Error("Preference differences: " +
            pending.map(change => change.domain + " [" + change.keys.join(", ") + "]").join(", "));
    }

    // Leave the GUI apps running. Each owns its menu items and helper processes.
    for (const {domain, defaults, desired, keys} of pending) {
        for (const key of keys) {
            defaults.setObjectForKey(desired.objectForKey(key), key);
        }
        if (!defaults.synchronize) throw new Error("Could not save " + domain);
    }
    return "Applied menu-bar preferences.";
}
