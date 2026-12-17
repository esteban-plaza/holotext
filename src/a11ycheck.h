#pragma once

#include <QTextStream>

class QQuickWindow;

namespace holotext {

// Walks the window's accessibility tree and reports what is missing: unnamed controls, controls
// that keyboard focus cannot reach. Prints one "a11y: ..." line per problem, then a summary line.
// Returns the number of problems.
int runA11yCheck(QQuickWindow* window, QTextStream& out);

} // namespace holotext
