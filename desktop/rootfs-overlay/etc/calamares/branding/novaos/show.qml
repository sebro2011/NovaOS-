import QtQuick 2.0
// Minimal slideshow for NovaOS Calamares
Rectangle {
    width: 800; height: 520; color: "#0a0e1a"
    Text {
        anchors.centerIn: parent
        text: "Installing NovaOS Aurora...\n512M /boot + rest / ext4\nDrivers: e1000, virtio, iwlwifi, NVMe\nDesktop: JWM + tint2"
        color: "#c0d0ff"; font.pixelSize: 18; horizontalAlignment: Text.AlignHCenter
    }
}
