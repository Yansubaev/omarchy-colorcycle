import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons

// Color-cycling pixel art on the desktop. Scenes are prepared by
// tools/convert.py into ~/.local/share/colorcycle/scenes. It draws on the
// Bottom layer, over the built-in background and under every window, so
// nothing has to be switched off: disabling the plugin brings the old
// wallpaper back as it was.
// ponytail: the built-in still wallpaper keeps its decoded texture underneath.
Item {
  id: root

  property var shell: null
  readonly property string sceneDir: Quickshell.env("HOME") + "/.local/share/colorcycle/scenes"
  readonly property int rotateMinutes: 20   // 0 = never change scene on its own
  readonly property real speed: 1.0         // Canvas Cycle's speedAdjust

  property var scenes: []
  property int sceneIndex: -1
  readonly property var scene: sceneIndex >= 0 ? scenes[sceneIndex] : null
  property var cycleVecs: []
  property real startMs: Date.now()
  property bool active: true

  function cv(i) { return cycleVecs[i] || Qt.vector4d(0, 0, 0, 0) }

  function pickScene(index) {
    if (scenes.length === 0) return
    sceneIndex = ((index % scenes.length) + scenes.length) % scenes.length
    startMs = Date.now()
    tick()
  }

  // Time of day: morning 5–10, day 10–17, evening 17–20, night 20–5.
  // A scene's part of the day comes from its title ("Seascape - Sunset").
  function slotOfHour(h) { return h >= 5 && h < 10 ? "morning" : h < 17 && h >= 10 ? "day" : h >= 17 && h < 20 ? "evening" : "night" }
  function slotOfScene(s) {
    var t = s.title.split(" - ").pop()
    return t === "Morning" || t === "Dawn" ? "morning"
      : t === "Dusk" || t === "Sunset" ? "evening"
      : t === "Night" ? "night" : "day"
  }
  function nowSlot() { return slotOfHour(new Date().getHours()) }

  // A random scene for the current part of the day, other than the one showing.
  function sceneForNow() {
    var slot = nowSlot(), fit = [], other = []
    for (var i = 0; i < scenes.length; i++) {
      if (i === sceneIndex) continue
      ;(slotOfScene(scenes[i]) === slot ? fit : other).push(i)
    }
    var pool = fit.length ? fit : other
    return pool.length ? pool[Math.floor(Math.random() * pool.length)] : sceneIndex
  }

  function randomScene() { fader.switchTo(sceneForNow()) }

  // Port of Palette.cycle() from Canvas Cycle (palette.js): only the shift
  // amount per cycle is computed here; the shader does the palette lookup.
  function tick() {
    if (!scene) return
    var t = Date.now() - startMs
    var vecs = []
    for (var i = 0; i < scene.cycles.length; i++) {
      var c = scene.cycles[i]   // [low, high, rate, reverse]
      var size = c[1] - c[0] + 1
      var rate = c[2] / Math.floor(280 / speed)
      var amount = t / (1000 / rate)
      if (c[3] === 3) {
        amount = amount % (size * 2)
        if (amount >= size) amount = size * 2 - amount
      } else if (c[3] === 4 || c[3] === 5) {
        amount = Math.sin(((amount % size) * Math.PI * 2) / size) + 1
        amount *= c[3] === 4 ? size / 4 : size / 2
      } else {
        amount = amount % size
      }
      vecs.push(Qt.vector4d(c[0], c[1], amount, c[3] === 2 ? 1 : 0))
    }
    cycleVecs = vecs
  }

  FileView {
    path: root.sceneDir + "/scenes.json"
    onLoaded: {
      try { root.scenes = JSON.parse(text()) } catch (e) { console.warn("colorcycle: bad scenes.json: " + e); return }
      root.pickScene(root.sceneForNow())
    }
    onLoadFailed: console.warn("colorcycle: no scenes in " + root.sceneDir + ", run tools/convert.py")
  }

  Timer {
    interval: 33
    repeat: true
    running: root.active && root.scene !== null
    onTriggered: root.tick()
  }

  Timer {
    interval: Math.max(1, root.rotateMinutes) * 60000
    repeat: true
    running: root.rotateMinutes > 0 && root.scenes.length > 1
    onTriggered: root.randomScene()
  }

  // When the part of the day changes, move to a scene that fits it.
  Timer {
    interval: 60000
    repeat: true
    running: root.scene !== null
    onTriggered: if (root.slotOfScene(root.scene) !== root.nowSlot()) root.randomScene()
  }

  // Fade through black when the scene changes.
  SequentialAnimation {
    id: fader
    property int target: 0
    function switchTo(i) { target = i; restart() }
    NumberAnimation { target: root; property: "fade"; to: 0; duration: Style.duration(400); easing.type: Easing.OutCubic }
    ScriptAction { script: root.pickScene(fader.target) }
    NumberAnimation { target: root; property: "fade"; to: 1; duration: Style.duration(600); easing.type: Easing.OutCubic }
  }
  property real fade: 1

  ShellIpc {
    target: "colorcycle"
    function next(): void { fader.switchTo(root.sceneIndex + 1) }
    function prev(): void { fader.switchTo(root.sceneIndex - 1) }
    function random(): void { root.randomScene() }
    function set(name: string): void {
      for (var i = 0; i < root.scenes.length; i++) if (root.scenes[i].name === name) return fader.switchTo(i)
    }
    function current(): string { return root.scene ? root.scene.name + " — " + root.scene.title + " [" + root.slotOfScene(root.scene) + ", now " + root.nowSlot() + "]" : "" }
    function list(): string { return root.scenes.map(function(s) { return s.name + "\t" + s.title }).join("\n") }
    function pause(): void { root.active = !root.active }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: panel
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      color: "black"
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.namespace: "omarchy-colorcycle"
      WlrLayershell.layer: WlrLayer.Bottom
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      Item {
        anchors.fill: parent
        clip: true
        visible: root.scene !== null
        opacity: root.fade

        // Cover the screen with the largest whole-number scale that fills it
        // (6x on a 4K screen), cropping the overflow, so pixels stay square.
        readonly property real dpr: panel.screen ? panel.screen.devicePixelRatio : 1
        readonly property int sw: root.scene ? root.scene.width : 640
        readonly property int sh: root.scene ? root.scene.height : 480
        readonly property real fitScale: Math.max(width * dpr / sw, height * dpr / sh)
        readonly property real pxScale: (Math.ceil(fitScale) - fitScale < 0.15 ? Math.ceil(fitScale) : fitScale) / dpr

        Image {
          id: indexImg
          visible: false
          smooth: false
          cache: false
          source: root.scene ? "file://" + root.sceneDir + "/" + root.scene.name + ".index.png" : ""
        }
        Image {
          id: paletteImg
          visible: false
          smooth: false
          cache: false
          source: root.scene ? "file://" + root.sceneDir + "/" + root.scene.name + ".palette.png" : ""
        }

        MouseArea {
          anchors.fill: parent
          onDoubleClicked: root.randomScene()
        }

        ShaderEffect {
          anchors.centerIn: parent
          width: parent.sw * parent.pxScale
          height: parent.sh * parent.pxScale
          property var indexMap: indexImg
          property var basePalette: paletteImg
          property vector4d c0: root.cv(0); property vector4d c1: root.cv(1)
          property vector4d c2: root.cv(2); property vector4d c3: root.cv(3)
          property vector4d c4: root.cv(4); property vector4d c5: root.cv(5)
          property vector4d c6: root.cv(6); property vector4d c7: root.cv(7)
          property vector4d c8: root.cv(8); property vector4d c9: root.cv(9)
          property vector4d c10: root.cv(10); property vector4d c11: root.cv(11)
          property vector4d c12: root.cv(12); property vector4d c13: root.cv(13)
          property vector4d c14: root.cv(14); property vector4d c15: root.cv(15)
          fragmentShader: Qt.resolvedUrl("shaders/cycle-v2.frag.qsb")
        }
      }
    }
  }
}
