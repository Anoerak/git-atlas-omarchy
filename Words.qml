import QtQuick
import qs.Commons as Commons
import "Model.js" as Model

// The words of the plugin in the language the shell speaks. The catalogs are flat JSON files in i18n/, one per Omarchy language code,
// and an English sentence is its own key, so the English shows where a catalog lacks it. Model.js is shared by the whole plugin: this
// hands it what turns a sentence into the user's language, and the texts the QML files write with Model.tr use the same catalogs.
Item {
  id: root
  visible: false

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  // Every text that Model.js works out reads the catalogs through this, so a text changes when the language does. The bar makes this
  // before the card, so that the card's first texts are already worked out through it.
  readonly property bool installed: {
    Model.addTranslator(root,
      function (text) { return strings.t(text) },
      function (one, many, n) { return strings.tn(one, n, n === 1 ? one : many) })
    return true
  }

  Component.onDestruction: Model.removeTranslator(root)
}
