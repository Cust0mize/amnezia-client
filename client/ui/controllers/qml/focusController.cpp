#include "focusController.h"

#include <QGuiApplication>
#include <QJSValue>
#include <QKeyEvent>
#include <QQmlApplicationEngine>
#include <QQuickItem>
#include <QQuickWindow>
#include <QStyleHints>

#include <algorithm>
#include <cmath>
#include <limits>

namespace
{
    constexpr qreal ensureVisibleMargin = 40;

    QQuickItem *focusChainRoot(QQuickItem *item)
    {
        for (QQuickItem *it = item; it; it = it->parentItem()) {
            if (it->inherits("QQuickPopupItem")) {
                return it;
            }
        }
        return item->window()->contentItem();
    }
}

FocusController::FocusController(QQmlApplicationEngine *engine, QObject *parent) : QObject { parent }
{
    QGuiApplication::styleHints()->setTabFocusBehavior(Qt::TabFocusAllControls);

    connect(engine, &QQmlApplicationEngine::objectCreated, this, [this](QObject *object) {
        if (auto *window = qobject_cast<QQuickWindow *>(object)) {
            window->installEventFilter(this);
            window->contentItem()->installEventFilter(this);
        }
    });
}

bool FocusController::eventFilter(QObject *watched, QEvent *event)
{
    if (event->type() != QEvent::KeyPress) {
        return false;
    }

    auto *keyEvent = static_cast<QKeyEvent *>(event);
    if (keyEvent->modifiers() & ~(Qt::ShiftModifier | Qt::KeypadModifier)) {
        return false;
    }

    if (auto *window = qobject_cast<QQuickWindow *>(watched)) {
        return handleNavigationKey(window, keyEvent);
    }

    if (auto *contentItem = qobject_cast<QQuickItem *>(watched)) {
        return handleBackKey(contentItem, keyEvent);
    }

    return false;
}

bool FocusController::handleNavigationKey(QQuickWindow *window, QKeyEvent *keyEvent)
{
    QQuickItem *current = window->activeFocusItem() ? window->activeFocusItem() : window->contentItem();
    const int key = keyEvent->key();

    bool forward = false;
    bool isArrow = false;
    switch (key) {
    case Qt::Key_Tab: forward = true; break;
    case Qt::Key_Backtab: forward = false; break;
    case Qt::Key_Down:
    case Qt::Key_Right:
        forward = true;
        isArrow = true;
        break;
    case Qt::Key_Up:
    case Qt::Key_Left:
        forward = false;
        isArrow = true;
        break;
    default: return false;
    }

    if (isArrow && wantsArrowKey(current, key)) {
        return false;
    }

    QQuickItem *root = focusChainRoot(current);
    sortListViewDelegates(root);

    QQuickItem *next = nullptr;
    if (isArrow && current != window->contentItem()) {
        next = findSpatialTarget(root, current, key);
    } else {
        next = current->nextItemInFocusChain(forward);
    }

    if (next && next != current) {
        next->forceActiveFocus(forward ? Qt::TabFocusReason : Qt::BacktabFocusReason);
        ensureVisible(next);
    }
    return true;
}

bool FocusController::handleBackKey(QQuickItem *contentItem, QKeyEvent *keyEvent)
{
    if (keyEvent->key() != Qt::Key_Escape && keyEvent->key() != Qt::Key_Back) {
        return false;
    }

    QQuickItem *focused = contentItem->window() ? contentItem->window()->activeFocusItem() : nullptr;
    if (focused && focusChainRoot(focused) != contentItem) {
        return false;
    }

    emit backRequested();
    return true;
}

bool FocusController::wantsArrowKey(const QQuickItem *item, int key)
{
    QVariant consumedKeys = item->property("consumedArrowKeys");
    if (consumedKeys.metaType() == QMetaType::fromType<QJSValue>()) {
        consumedKeys = consumedKeys.value<QJSValue>().toVariant();
    }
    const QVariantList keys = consumedKeys.toList();
    for (const QVariant &consumedKey : keys) {
        if (consumedKey.toInt() == key) {
            return true;
        }
    }

    if (item->inherits("QQuickTextEdit")) {
        return !item->property("readOnly").toBool();
    }
    if (item->inherits("QQuickTextInput")) {
        return key == Qt::Key_Left || key == Qt::Key_Right;
    }
    return false;
}

void FocusController::collectFocusableItems(QQuickItem *root, QList<QQuickItem *> &out)
{
    if (!root || !root->isVisible() || !root->isEnabled() || root->opacity() <= 0.0) {
        return;
    }

    if (root->activeFocusOnTab() && root->width() > 0 && root->height() > 0) {
        out.append(root);
    }

    const QList<QQuickItem *> children = root->childItems();
    for (QQuickItem *child : children) {
        collectFocusableItems(child, out);
    }
}

QQuickItem *FocusController::findSpatialTarget(QQuickItem *root, QQuickItem *current, int key)
{
    QList<QQuickItem *> candidates;
    collectFocusableItems(root, candidates);

    const QRectF currRect = current->mapRectToScene(current->boundingRect());
    const QPointF currCenter = currRect.center();

    QQuickItem *bestItem = nullptr;
    qreal bestScore = std::numeric_limits<qreal>::max();

    for (QQuickItem *candidate : candidates) {
        if (candidate == current) {
            continue;
        }

        const QRectF candRect = candidate->mapRectToScene(candidate->boundingRect());
        const QPointF candCenter = candRect.center();
        const qreal dx = candCenter.x() - currCenter.x();
        const qreal dy = candCenter.y() - currCenter.y();

        qreal primary = 0;
        qreal secondary = 0;
        bool overlappingPerpendicular = false;

        switch (key) {
        case Qt::Key_Left:
            if (dx >= -1.0) continue;
            primary = -dx;
            secondary = std::abs(dy);
            overlappingPerpendicular = candRect.top() < currRect.bottom() && candRect.bottom() > currRect.top();
            break;
        case Qt::Key_Right:
            if (dx <= 1.0) continue;
            primary = dx;
            secondary = std::abs(dy);
            overlappingPerpendicular = candRect.top() < currRect.bottom() && candRect.bottom() > currRect.top();
            break;
        case Qt::Key_Up:
            if (dy >= -1.0) continue;
            primary = -dy;
            secondary = std::abs(dx);
            overlappingPerpendicular = candRect.left() < currRect.right() && candRect.right() > currRect.left();
            break;
        case Qt::Key_Down:
            if (dy <= 1.0) continue;
            primary = dy;
            secondary = std::abs(dx);
            overlappingPerpendicular = candRect.left() < currRect.right() && candRect.right() > currRect.left();
            break;
        default:
            return nullptr;
        }

        const qreal secondaryWeight = overlappingPerpendicular ? 1.0 : 9.0;
        const qreal score = primary * primary + secondaryWeight * secondary * secondary;
        if (score < bestScore) {
            bestScore = score;
            bestItem = candidate;
        }
    }

    return bestItem;
}

void FocusController::sortListViewDelegates(QQuickItem *root)
{
    if (!root->isVisible()) {
        return;
    }

    if (root->inherits("QQuickListView")) {
        if (auto *contentItem = root->property("contentItem").value<QQuickItem *>()) {
            QList<QQuickItem *> delegates = contentItem->childItems();
            const auto byPosition = [](const QQuickItem *a, const QQuickItem *b) {
                return a->y() != b->y() ? a->y() < b->y() : a->x() < b->x();
            };
            if (!std::is_sorted(delegates.cbegin(), delegates.cend(), byPosition)) {
                std::stable_sort(delegates.begin(), delegates.end(), byPosition);
                for (qsizetype i = 1; i < delegates.size(); ++i) {
                    delegates.at(i)->stackAfter(delegates.at(i - 1));
                }
            }
        }
    }

    const QList<QQuickItem *> children = root->childItems();
    for (QQuickItem *child : children) {
        sortListViewDelegates(child);
    }
}

void FocusController::ensureVisible(QQuickItem *item)
{
    for (QQuickItem *flickable = item->parentItem(); flickable; flickable = flickable->parentItem()) {
        if (!flickable->inherits("QQuickFlickable")) {
            continue;
        }

        auto *contentItem = flickable->property("contentItem").value<QQuickItem *>();
        if (!contentItem) {
            continue;
        }

        const QRectF rect = item->mapRectToItem(contentItem, item->boundingRect());
        scrollToRange(flickable, rect.top(), rect.bottom(), flickable->height(), "contentY", "originY",
                      "contentHeight", "topMargin", "bottomMargin");
        scrollToRange(flickable, rect.left(), rect.right(), flickable->width(), "contentX", "originX",
                      "contentWidth", "leftMargin", "rightMargin");
    }
}

void FocusController::scrollToRange(QQuickItem *flickable, qreal start, qreal end, qreal viewSize, const char *position,
                                   const char *origin, const char *contentSize, const char *startMargin,
                                   const char *endMargin)
{
    const qreal current = flickable->property(position).toReal();

    qreal target = current;
    if (start < current) {
        target = start - ensureVisibleMargin;
    } else if (end > current + viewSize) {
        target = std::min(end - viewSize + ensureVisibleMargin, start - ensureVisibleMargin);
    }

    if (target != current) {
        const qreal min = flickable->property(origin).toReal() - flickable->property(startMargin).toReal();
        const qreal max = flickable->property(origin).toReal() + flickable->property(contentSize).toReal()
                + flickable->property(endMargin).toReal() - viewSize;
        flickable->setProperty(position, std::clamp(target, min, std::max(min, max)));
    }
}
