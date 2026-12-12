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
    // Dark is the Bento theme: near-black canvas, tiles nested window -> windowPanel -> windowCard -> windowInset,
    // and a violet-to-cyan accent (accent -> accentAlt) kept for the active route and the primary action.
    // Light is its daytime counterpart.
    //                                      Light                 Dark
    //                                      Disabled   Enabled    Disabled   Enabled
    DECLARE_QGC_COLOR(window,               "#f3f4f8", "#f3f4f8", "#07080b", "#07080b")
    DECLARE_QGC_COLOR(windowTransparent,    "#ccf3f4f8", "#ccf3f4f8", "#cc07080b", "#cc07080b")
    DECLARE_QGC_COLOR(windowPanel,          "#ffffff", "#ffffff", "#0f1116", "#0f1116")
    DECLARE_QGC_COLOR(windowCard,           "#f3f5f9", "#f3f5f9", "#151821", "#151821")
    DECLARE_QGC_COLOR(windowInset,          "#eceff5", "#e8ebf2", "#1c2029", "#1c2029")
    DECLARE_QGC_COLOR(borderSubtle,         "#140f1222", "#140f1222", "#12ffffff", "#12ffffff")
    DECLARE_QGC_COLOR(textPrimary,          "#a3a8b8", "#0f1222", "#5b6172", "#eef0f6")
    DECLARE_QGC_COLOR(textSecondary,        "#b4b9c6", "#5b6172", "#4a4f5d", "#8a90a2")
    DECLARE_QGC_COLOR(textTertiary,         "#c3c7d2", "#8a90a2", "#3d424e", "#5b6172")
    DECLARE_QGC_COLOR(accent,               "#d6d0f5", "#6d4df2", "#2a2540", "#7c5cff")
    DECLARE_QGC_COLOR(accentAlt,            "#c9eef5", "#0ea5c6", "#1b3a42", "#22d3ee")
    DECLARE_QGC_COLOR(accentSubtle,         "#f3f5f9", "#ece8fe", "#151821", "#231d45")
    DECLARE_QGC_COLOR(accentText,           "#5b6172", "#ffffff", "#8a90a2", "#ffffff")
    DECLARE_QGC_COLOR(errorText,            "#dc2626", "#dc2626", "#f87171", "#f87171")
    DECLARE_QGC_COLOR(warningText,          "#b45309", "#b45309", "#fbbf24", "#fbbf24")
    DECLARE_QGC_COLOR(successText,          "#059669", "#059669", "#34d399", "#34d399")
    DECLARE_QGC_COLOR(mapButton,            "#585858", "#333333", "#585858", "#000000")
    DECLARE_QGC_COLOR(mapButtonHighlight,   "#585858", "#6d4df2", "#585858", "#7c5cff")
    DECLARE_QGC_COLOR(mapIndicator,         "#585858", "#be781c", "#585858", "#be781c")
    DECLARE_QGC_COLOR(mapIndicatorChild,    "#585858", "#766043", "#585858", "#766043")
    DECLARE_QGC_COLOR(colorGreen,           "#059669", "#059669", "#34d399", "#34d399")
    DECLARE_QGC_COLOR(colorYellow,          "#ca8a04", "#ca8a04", "#fbbf24", "#fbbf24")
    DECLARE_QGC_COLOR(colorYellowGreen,     "#65a30d", "#65a30d", "#a3e635", "#a3e635")
    DECLARE_QGC_COLOR(colorOrange,          "#d97706", "#d97706", "#fb923c", "#fb923c")
    DECLARE_QGC_COLOR(colorRed,             "#dc2626", "#dc2626", "#f87171", "#f87171")
    DECLARE_QGC_COLOR(colorGrey,            "#808080", "#808080", "#8a90a2", "#8a90a2")
    DECLARE_QGC_COLOR(colorBlue,            "#2563eb", "#2563eb", "#60a5fa", "#60a5fa")
    DECLARE_QGC_COLOR(alertBackground,      "#fbbf24", "#fbbf24", "#fbbf24", "#fbbf24")
    DECLARE_QGC_COLOR(alertBorder,          "#d97706", "#d97706", "#d97706", "#d97706")
    DECLARE_QGC_COLOR(alertText,            "#1a1300", "#1a1300", "#1a1300", "#1a1300")
    DECLARE_QGC_COLOR(missionItemEditor,    "#585858", "#ece8fe", "#585858", "#151821")
    DECLARE_QGC_COLOR(toolStripHoverColor,  "#585858", "#eceff5", "#585858", "#1c2029")
    DECLARE_QGC_COLOR(toolbarBackground,    "#00ffffff", "#00ffffff", "#00222222", "#00222222")
    // Floating controls over the map: a translucent tint edged by a hairline
    DECLARE_QGC_COLOR(glass,                "#d1ffffff", "#d1ffffff", "#9e0f1116", "#9e0f1116")
    DECLARE_QGC_COLOR(glassStrong,          "#ebffffff", "#ebffffff", "#e60f1116", "#e60f1116")
    DECLARE_QGC_COLOR(glassBorder,          "#1f0f1222", "#1f0f1222", "#1fffffff", "#1fffffff")
    DECLARE_QGC_COLOR(modifiedParamValue,   "#bf7539", "#bf7539", "#de8500", "#de8500")

    // Colors not affecting by theming
    //                                                      Disabled     Enabled
    DECLARE_QGC_NONTHEMED_COLOR(brandPrimary,               "#1D2530", "#1D2530")
    DECLARE_QGC_NONTHEMED_COLOR(brandAccent,                "#48D6FF", "#6045c5")
    DECLARE_QGC_NONTHEMED_COLOR(toolStripFGColor,           "#707070", "#ffffff")
    DECLARE_QGC_NONTHEMED_COLOR(photoCaptureButtonColor,    "#707070", "#ffffff")
    DECLARE_QGC_NONTHEMED_COLOR(videoCaptureButtonColor,    "#f89a9e", "#f32836")

    // Colors not affecting by theming or enable/disable
    DECLARE_QGC_SINGLE_COLOR(mapWidgetBorderLight,          "#ffffff")
    DECLARE_QGC_SINGLE_COLOR(mapWidgetBorderDark,           "#000000")
    DECLARE_QGC_SINGLE_COLOR(mapMissionTrajectory,          "#8b74ff")
    DECLARE_QGC_SINGLE_COLOR(surveyPolygonInterior,         "#22d3ee")
    DECLARE_QGC_SINGLE_COLOR(surveyPolygonTerrainCollision, "red")
    // Attitude indicator: sky above the horizon, ground below
    DECLARE_QGC_SINGLE_COLOR(attitudeSky,                   "#3b5bdb")
    DECLARE_QGC_SINGLE_COLOR(attitudeGround,                "#7a5a3a")
    // Badge fills sized for indicatorText (white) at >= 4.5:1 contrast in either theme
    DECLARE_QGC_SINGLE_COLOR(errorIndicator,                "#dc2626")
    DECLARE_QGC_SINGLE_COLOR(warningIndicator,              "#b45309")
    DECLARE_QGC_SINGLE_COLOR(successIndicator,              "#047857")
    DECLARE_QGC_SINGLE_COLOR(indicatorText,                 "#ffffff")
    // Soft drop shadow under floating panels
    DECLARE_QGC_SINGLE_COLOR(panelShadow,                   "#73000000")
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
