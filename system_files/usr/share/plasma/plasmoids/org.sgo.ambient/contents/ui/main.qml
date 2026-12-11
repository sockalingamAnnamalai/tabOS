/*
 * Ambient screen for Surface Go Tablet OS.
 * Black and white, almost static: the clock redraws once a minute, the
 * headline changes every 20 seconds, weather and headlines refresh every
 * 30 minutes. Tap anywhere to close; tap the place name to change it.
 *
 * Data sources (no account, no API key):
 *   weather   https://open-meteo.com  (only the chosen place's coordinates are sent)
 *   headlines public RSS feeds of BBC World, NPR World, Al Jazeera and DW (titles only)
 */
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation

    readonly property var feeds: [
        { name: "BBC", url: "https://feeds.bbci.co.uk/news/world/rss.xml" },
        { name: "NPR", url: "https://feeds.npr.org/1004/rss.xml" },
        { name: "Al Jazeera", url: "https://www.aljazeera.com/xml/rss/all.xml" },
        { name: "DW", url: "https://rss.dw.com/rdf/rss-en-world" }
    ]
    property var headlines: []
    property int headlineIndex: 0
    property string weatherNow: ""
    property string weatherDay: ""
    property string status: ""
    property date now: new Date()

    readonly property bool hasPlace: Plasmoid.configuration.place !== ""

    function get(url, done) {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = function () {
            if (xhr.readyState === XMLHttpRequest.DONE)
                done(xhr.status === 200 ? xhr.responseText : null);
        };
        xhr.open("GET", url);
        xhr.send();
    }

    function describe(code) {
        if (code === 0) return "Clear";
        if (code <= 2) return "Partly cloudy";
        if (code === 3) return "Cloudy";
        if (code === 45 || code === 48) return "Fog";
        if (code >= 51 && code <= 57) return "Drizzle";
        if (code >= 61 && code <= 67) return "Rain";
        if (code >= 71 && code <= 77) return "Snow";
        if (code >= 80 && code <= 82) return "Showers";
        if (code >= 85 && code <= 86) return "Snow showers";
        if (code >= 95) return "Thunderstorm";
        return "";
    }

    function refreshWeather() {
        if (!hasPlace) return;
        const unit = Plasmoid.configuration.useFahrenheit ? "&temperature_unit=fahrenheit" : "";
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + Plasmoid.configuration.latitude
            + "&longitude=" + Plasmoid.configuration.longitude
            + "&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&timezone=auto" + unit;
        get(url, function (text) {
            if (!text) { status = "Weather unavailable (offline?)"; return; }
            try {
                const d = JSON.parse(text);
                const deg = Plasmoid.configuration.useFahrenheit ? "°F" : "°";
                weatherNow = Math.round(d.current.temperature_2m) + deg + "  " + describe(d.current.weather_code);
                weatherDay = "H " + Math.round(d.daily.temperature_2m_max[0]) + deg
                           + "   L " + Math.round(d.daily.temperature_2m_min[0]) + deg;
                status = "";
            } catch (e) { status = "Weather unavailable"; }
        });
    }

    function decode(s) {
        return s.replace(/<!\[CDATA\[([\s\S]*?)\]\]>/g, "$1").replace(/<[^>]+>/g, "")
                .replace(/&amp;/g, "&").replace(/&quot;/g, "\"").replace(/&#39;|&apos;/g, "'")
                .replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&#8217;/g, "’").trim();
    }

    function refreshHeadlines() {
        const collected = [];
        let pending = feeds.length;
        feeds.forEach(function (feed) {
            get(feed.url, function (text) {
                if (text) {
                    const re = /<item[\s>][\s\S]*?<title>([\s\S]*?)<\/title>/g;
                    let m, n = 0;
                    while ((m = re.exec(text)) !== null && n < 8) {
                        const t = decode(m[1]);
                        if (t.length > 0) { collected.push({ source: feed.name, title: t }); n++; }
                    }
                }
                pending--;
                if (pending === 0 && collected.length > 0) {
                    // Interleave sources so one outlet doesn't dominate.
                    const bySource = {};
                    collected.forEach(function (h) { (bySource[h.source] = bySource[h.source] || []).push(h); });
                    const mixed = [];
                    for (let i = 0; i < 8; i++)
                        Object.keys(bySource).forEach(function (k) { if (bySource[k][i]) mixed.push(bySource[k][i]); });
                    headlines = mixed;
                    headlineIndex = 0;
                }
            });
        });
    }

    function setPlace(name) {
        if (name.trim() === "") return;
        status = "Looking up " + name + "…";
        get("https://geocoding-api.open-meteo.com/v1/search?count=1&language=en&format=json&name="
            + encodeURIComponent(name.trim()), function (text) {
            try {
                const r = JSON.parse(text).results[0];
                Plasmoid.configuration.latitude = r.latitude;
                Plasmoid.configuration.longitude = r.longitude;
                Plasmoid.configuration.place = r.name + (r.country ? ", " + r.country : "");
                Plasmoid.configuration.useFahrenheit = (r.country_code === "US");
                status = "";
                refreshWeather();
            } catch (e) { status = "Place not found. Tap to try again."; }
        });
    }

    Component.onCompleted: { refreshWeather(); refreshHeadlines(); }

    Timer { // align to the next minute, then tick once a minute
        id: clockTimer
        interval: (60 - new Date().getSeconds()) * 1000
        running: true; repeat: true
        onTriggered: { root.now = new Date(); interval = 60000; }
    }
    Timer { interval: 30 * 60 * 1000; running: true; repeat: true
            onTriggered: { refreshWeather(); refreshHeadlines(); } }
    Timer { interval: 20000; running: headlines.length > 1; repeat: true
            onTriggered: headlineIndex = (headlineIndex + 1) % headlines.length }

    fullRepresentation: Rectangle {
        color: "black"
        Layout.minimumWidth: 400
        Layout.minimumHeight: 300

        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.max(24, parent.width * 0.06)
            spacing: parent.height * 0.02

            Text {
                text: Qt.formatTime(root.now, Qt.locale().timeFormat(Locale.ShortFormat).replace(/:ss/, ""))
                color: "white"; font.family: "Inter"; font.weight: Font.Light
                font.pixelSize: Math.min(parent.width * 0.22, 260)
                Layout.alignment: Qt.AlignLeft
            }
            Text {
                text: Qt.formatDate(root.now, "dddd d MMMM")
                color: "#bbbbbb"; font.family: "Inter"; font.pixelSize: Math.min(parent.width * 0.04, 40)
            }
            Item { Layout.preferredHeight: parent.height * 0.03 }
            Text {
                visible: root.hasPlace
                text: root.weatherNow + (root.weatherDay ? "    " + root.weatherDay : "")
                color: "white"; font.family: "Inter"; font.pixelSize: Math.min(parent.width * 0.045, 44)
            }
            Text {
                text: root.hasPlace ? Plasmoid.configuration.place : "Tap here to set your town for weather"
                color: "#888888"; font.family: "Inter"; font.pixelSize: Math.min(parent.width * 0.03, 28)
                MouseArea { anchors.fill: parent; onClicked: placeBox.open() }
            }
            Item { Layout.fillHeight: true }
            Text {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                text: root.headlines.length ? root.headlines[root.headlineIndex].title : "Loading headlines…"
                color: "white"; font.family: "Inter"; font.pixelSize: Math.min(parent.width * 0.04, 38)
            }
            Text {
                text: root.status !== "" ? root.status
                      : (root.headlines.length ? root.headlines[root.headlineIndex].source : "")
                color: "#777777"; font.family: "Inter"; font.pixelSize: Math.min(parent.width * 0.025, 24)
            }
        }

        QQC2.Dialog {
            id: placeBox
            anchors.centerIn: parent
            modal: true
            title: "Your town or city"
            standardButtons: QQC2.Dialog.Ok | QQC2.Dialog.Cancel
            QQC2.TextField { id: placeField; width: 320; placeholderText: "e.g. Chennai" }
            onAccepted: root.setPlace(placeField.text)
        }
    }
}
