#pragma once
#include <QSyntaxHighlighter>
#include <QRegularExpression>
#include <QTextDocument>

class JsonHighlighter : public QSyntaxHighlighter
{
    Q_OBJECT
    bool dark = false;
public:
    void setDark(bool value)
    {
        dark = value;
        rehighlight();
    }

    Q_SLOT void updateTheme() { setDark(sender()->property("dark").toBool()); }

    using QSyntaxHighlighter::QSyntaxHighlighter;

protected:
    void highlightBlock(const QString &text) override;
};
