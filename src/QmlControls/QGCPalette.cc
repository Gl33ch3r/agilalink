#include "QGCPalette.h"
#include "QGCCorePlugin.h"

#include <QtCore/QDebug>

QList<QGCPalette*>   QGCPalette::_paletteObjects;

QGCPalette::Theme QGCPalette::_theme = QGCPalette::Dark;

QMap<int, QMap<int, QMap<QString, QColor>>> QGCPalette::_colorInfoMap;

QStringList QGCPalette::_colors;

QGCPalette::QGCPalette(QObject* parent) :
    QObject(parent),
    _colorGroupEnabled(true)
{
    if (_colorInfoMap.isEmpty()) {
        _buildMap();
    }

    // We have to keep track of all QGCPalette objects in the system so we can signal theme change to all of them
    _paletteObjects += this;
}

QGCPalette::~QGCPalette()
{
    bool fSuccess = _paletteObjects.removeOne(this);
    if (!fSuccess) {
        qWarning() << "Internal error";
    }
}

void QGCPalette::_buildMap()
{
    // clang-format off
    // Light is the Daylight theme (high contrast in sun), Dark is the Night theme (protects night vision)
    //                                      Light                 Dark
    //                                      Disabled   Enabled    Disabled   Enabled
    // Surfaces nest window -> windowPanel -> windowCard; windowInset is for input wells inside any of them
    DECLARE_QGC_COLOR(window,               "#e4e8e3", "#e4e8e3", "#0d141b", "#0d141b")
    DECLARE_QGC_COLOR(windowTransparent,    "#cce4e8e3", "#cce4e8e3", "#cc0d141b", "#cc0d141b")
    DECLARE_QGC_COLOR(windowPanel,          "#f3f5f2", "#f3f5f2", "#151c24", "#151c24")
    DECLARE_QGC_COLOR(windowCard,           "#eaeee9", "#eaeee9", "#1b242e", "#1b242e")
    DECLARE_QGC_COLOR(windowInset,          "#e4e8e3", "#ffffff", "#0f161d", "#0f161d")
    DECLARE_QGC_COLOR(borderSubtle,         "#dde2de", "#d5dbd6", "#222c37", "#2a3644")
    DECLARE_QGC_COLOR(textPrimary,          "#9aa4ad", "#14202b", "#56626e", "#e8edf2")
    DECLARE_QGC_COLOR(textSecondary,        "#aeb6bd", "#4a5866", "#45505b", "#9aa7b4")
    DECLARE_QGC_COLOR(accent,               "#d5dbd6", "#2f6fc9", "#2a3644", "#5b9bea")
    DECLARE_QGC_COLOR(accentSubtle,         "#eaeee9", "#e0eaf8", "#151c24", "#16283d")
    DECLARE_QGC_COLOR(accentText,           "#4a5866", "#ffffff", "#9aa7b4", "#0d141b")
    DECLARE_QGC_COLOR(errorText,            "#c21f35", "#c21f35", "#ff6b7a", "#ff6b7a")
    DECLARE_QGC_COLOR(warningText,          "#8a5a00", "#8a5a00", "#f2b53a", "#f2b53a")
    DECLARE_QGC_COLOR(successText,          "#22744a", "#22744a", "#3fb27a", "#3fb27a")
    DECLARE_QGC_COLOR(mapButton,            "#585858", "#333333", "#585858", "#000000")
    DECLARE_QGC_COLOR(mapButtonHighlight,   "#585858", "#2f6fc9", "#585858", "#5b9bea")
    DECLARE_QGC_COLOR(mapIndicator,         "#585858", "#be781c", "#585858", "#be781c")
    DECLARE_QGC_COLOR(mapIndicatorChild,    "#585858", "#766043", "#585858", "#766043")
    DECLARE_QGC_COLOR(colorGreen,           "#2e8b57", "#2e8b57", "#3fb27a", "#3fb27a")
    DECLARE_QGC_COLOR(colorYellow,          "#c48a00", "#c48a00", "#f2c94c", "#f2c94c")
    DECLARE_QGC_COLOR(colorYellowGreen,     "#799f26", "#799f26", "#9dbe2f", "#9dbe2f")
    DECLARE_QGC_COLOR(colorOrange,          "#c97a00", "#c97a00", "#f2a900", "#f2a900")
    DECLARE_QGC_COLOR(colorRed,             "#d7263d", "#d7263d", "#f0475b", "#f0475b")
    DECLARE_QGC_COLOR(colorGrey,            "#808080", "#808080", "#bfbfbf", "#bfbfbf")
    DECLARE_QGC_COLOR(colorBlue,            "#2f6fc9", "#2f6fc9", "#5b9bea", "#5b9bea")
    DECLARE_QGC_COLOR(alertBackground,      "#f2a900", "#f2a900", "#f2a900", "#f2a900")
    DECLARE_QGC_COLOR(alertBorder,          "#c48a00", "#c48a00", "#c48a00", "#c48a00")
    DECLARE_QGC_COLOR(alertText,            "#14202b", "#14202b", "#14202b", "#14202b")
    DECLARE_QGC_COLOR(missionItemEditor,    "#585858", "#e0eaf8", "#585858", "#16283d")
    DECLARE_QGC_COLOR(toolStripHoverColor,  "#585858", "#dde2de", "#585858", "#2a3644")
    DECLARE_QGC_COLOR(toolbarBackground,    "#00ffffff", "#00ffffff", "#00222222", "#00222222")
    DECLARE_QGC_COLOR(modifiedParamValue,   "#bf7539", "#bf7539", "#de8500", "#de8500")

    // Colors not affecting by theming
    //                                                      Disabled     Enabled
    DECLARE_QGC_NONTHEMED_COLOR(brandPrimary,               "#14202B", "#14202B")
    DECLARE_QGC_NONTHEMED_COLOR(brandAccent,                "#48D6FF", "#6045c5")
    DECLARE_QGC_NONTHEMED_COLOR(toolStripFGColor,           "#707070", "#ffffff")
    DECLARE_QGC_NONTHEMED_COLOR(photoCaptureButtonColor,    "#707070", "#ffffff")
    DECLARE_QGC_NONTHEMED_COLOR(videoCaptureButtonColor,    "#f89a9e", "#f32836")

    // Colors not affecting by theming or enable/disable
    DECLARE_QGC_SINGLE_COLOR(mapWidgetBorderLight,          "#ffffff")
    DECLARE_QGC_SINGLE_COLOR(mapWidgetBorderDark,           "#000000")
    DECLARE_QGC_SINGLE_COLOR(mapMissionTrajectory,          "#ffa000")
    DECLARE_QGC_SINGLE_COLOR(surveyPolygonInterior,         "green")
    DECLARE_QGC_SINGLE_COLOR(surveyPolygonTerrainCollision, "red")
    // Badge fills sized for indicatorText (white) at >= 4.5:1 contrast in either theme
    DECLARE_QGC_SINGLE_COLOR(errorIndicator,                "#d7263d")
    DECLARE_QGC_SINGLE_COLOR(warningIndicator,              "#b45309")
    DECLARE_QGC_SINGLE_COLOR(successIndicator,              "#2e7d32")
    DECLARE_QGC_SINGLE_COLOR(indicatorText,                 "#ffffff")
    // clang-format on
}

void QGCPalette::setColorGroupEnabled(bool enabled)
{
    _colorGroupEnabled = enabled;
    emit paletteChanged();
}

void QGCPalette::setGlobalTheme(Theme newTheme)
{
    // Mobile build does not have themes
    if (_theme != newTheme) {
        _theme = newTheme;
        _signalPaletteChangeToAll();
    }
}

void QGCPalette::_signalPaletteChangeToAll()
{
    // Notify all objects of the new theme
    for (QGCPalette *palette : std::as_const(_paletteObjects)) {
        palette->_signalPaletteChanged();
    }
}

void QGCPalette::_signalPaletteChanged()
{
    emit paletteChanged();
}
