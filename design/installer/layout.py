# Writes the saved layout of the installer window. make.sh runs this.
import sys
from ds_store import DSStore
from mac_alias import Alias
mount, output = sys.argv[1:]
alias = Alias.for_file(mount + "/.background.tiff")
alias.volume.posix_path = "/Volumes/Tuck"
with DSStore.open(output, "w+") as d:
    d["."]["bwsp"] = {
        "WindowBounds": "{{240, 160}, {660, 356}}", "ShowStatusBar": False, "ShowToolbar": False, "ShowTabView": False,
        "ShowPathbar": False, "ShowSidebar": False, "ContainerShowSidebar": False, "PreviewPaneVisibility": False,
        "SidebarWidth": 180}
    d["."]["icvp"] = {
        "viewOptionsVersion": 1, "backgroundType": 2, "backgroundImageAlias": alias.to_bytes(),
        "backgroundColorRed": 1.0, "backgroundColorGreen": 1.0, "backgroundColorBlue": 1.0,
        "iconSize": 112.0, "textSize": 14.0, "labelOnBottom": True, "arrangeBy": "none", "gridSpacing": 100.0,
        "gridOffsetX": 0.0, "gridOffsetY": 0.0, "scrollPositionX": 0.0, "scrollPositionY": 0.0,
        "showIconPreview": False, "showItemInfo": False}
    d["."]["vSrn"] = ("long", 1)
    d["."]["icvl"] = ("type", b"icnv")
    d["Tuck.app"]["Iloc"] = (170, 134)
    d["Applications"]["Iloc"] = (490, 134)
