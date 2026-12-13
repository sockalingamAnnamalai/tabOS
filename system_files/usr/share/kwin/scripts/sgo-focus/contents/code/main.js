// tabOS focus mode. When an app window comes to the front, ask the user
// service sgo-focus@<front pid>-<other pids>.service to give that app the
// highest processor and disk priority and every other app window the lowest.
// Apps are not frozen, so music, downloads and closing from the app switcher
// keep working; they just get almost nothing while the front app is busy.
function isApp(w) {
    return w && w.normalWindow && !w.skipTaskbar && w.pid > 0 &&
        w.resourceClass !== "plasmashell" && w.resourceClass !== "kwin_wayland";
}

function apply(active) {
    if (!isApp(active)) {
        return; // home screen, panels, popups: leave priorities as they are
    }
    var pids = [active.pid];
    var all = workspace.windowList();
    for (var i = 0; i < all.length; i++) {
        if (isApp(all[i]) && pids.indexOf(all[i].pid) < 0) {
            pids.push(all[i].pid);
        }
    }
    print("sgo-focus: front " + active.resourceClass + " pids " + pids.join("-"));
    callDBus("org.freedesktop.systemd1", "/org/freedesktop/systemd1",
             "org.freedesktop.systemd1.Manager", "StartUnit",
             "sgo-focus@" + pids.join("-") + ".service", "replace");
}

workspace.windowActivated.connect(apply);
