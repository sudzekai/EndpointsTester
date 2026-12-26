#include "highlight.h"

void JsonHighlighter::highlightBlock(const QString &text)
{
    static const QRegularExpression pattern(
        R"json("(?:[^"\\]|\\.)*"(\s*:)?|\b(?:true|false|null)\b|-?\b\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)json");
    if (text.size() > 20000)
        return;
    auto matches = pattern.globalMatch(text);
    while (matches.hasNext()) {
        auto match = matches.next();
        auto color = match.hasCaptured(1) ? (dark ? "#94b6ff" : "#325ab6")
            : match.capturedView().startsWith('"') ? (dark ? "#67dcac" : "#08795a")
            : (dark ? "#dfa4ff" : "#9346b2");
        setFormat(match.capturedStart(), match.capturedLength(), QColor(color));
    }
}
