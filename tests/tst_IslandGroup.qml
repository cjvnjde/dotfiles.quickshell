import QtQuick
import QtTest
import ".."

TestCase {
    id: tests
    name: "IslandGroup"
    width: 640
    height: 320
    visible: true
    when: windowShown

    Component {
        id: fixtureComponent
        Item {
            width: tests.width
            height: tests.height
            property alias leftDrawer: leftGroup
            property alias rightDrawer: rightGroup
            property alias firstIsland: firstChild
            property alias secondIsland: secondChild
            property alias rightIsland: rightChild

            IslandGroup {
                id: leftGroup
                anchors.right: parent.right
                anchors.rightMargin: 40
                y: 60
                base: "#1e1e2e"
                surface: "#313244"
                foreground: "#cdd6f4"
                lavender: "#b4befe"
                persistentIslands: [firstChild.active ? firstChild : null,
                    secondChild.active ? secondChild : null]

                Rectangle {
                    id: firstChild
                    property bool active: false
                    width: 30
                    height: 20
                    color: "#1e1e2e"
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: firstChild.active = !firstChild.active
                    }
                }
                Rectangle {
                    id: secondChild
                    property bool active: false
                    width: 40
                    height: 20
                    color: "#1e1e2e"
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: secondChild.active = !secondChild.active
                    }
                }
            }

            IslandGroup {
                id: rightGroup
                x: 40
                y: 160
                direction: Qt.RightEdge
                base: "#1e1e2e"
                surface: "#313244"
                foreground: "#cdd6f4"
                lavender: "#b4befe"

                persistentIslands: rightChild.active ? [rightChild] : []
                Rectangle {
                    id: rightChild
                    property bool active: false
                    width: 30
                    height: 20
                    color: "#1e1e2e"
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: rightChild.active = !rightChild.active
                    }
                }
            }
        }
    }

    property var fixture

    function init() {
        fixture = createTemporaryObject(fixtureComponent, tests);
        verify(fixture !== null);
        mouseMove(tests, 320, 280);
    }

    function toggleX(group) {
        return group.direction === Qt.LeftEdge ? group.width - 10 : 10;
    }

    function test_hoverAcrossChildrenAndGaps() {
        const group = fixture.leftDrawer;
        mouseMove(group, toggleX(group), 10);
        tryCompare(group, "expanded", true);
        tryCompare(group, "width", 98);
        mouseMove(fixture.firstIsland, 15, 10);
        compare(group.expanded, true);
        mouseMove(fixture.firstIsland, fixture.firstIsland.width + 2, 10);
        compare(group.expanded, true);
        mouseMove(fixture.secondIsland, 20, 10);
        compare(group.expanded, true);
        mouseMove(tests, 320, 280);
        tryCompare(group, "expanded", false);
        tryCompare(group, "width", 20);
    }

    function test_clickPinsAndSecondClickCloses() {
        const group = fixture.leftDrawer;
        mouseMove(group, toggleX(group), 10);
        tryCompare(group, "width", 98);
        mouseClick(group, toggleX(group), 10);
        compare(group.pinned, true);
        mouseMove(tests, 320, 280);
        compare(group.expanded, true);
        mouseMove(group, toggleX(group), 10);
        mouseClick(group, toggleX(group), 10);
        compare(group.pinned, false);
        tryCompare(group, "expanded", false);
        tryCompare(group, "width", 20);
        // Staying on the toggle must not reopen it; leaving and returning should.
        mouseMove(group, toggleX(group), 10);
        compare(group.expanded, false);
        mouseMove(tests, 320, 280);
        mouseMove(group, toggleX(group), 10);
        tryCompare(group, "expanded", true);
    }

    function test_directionKeepsToggleAnchored_data() {
        return [{ tag: "left", side: "leftDrawer" }, { tag: "right", side: "rightDrawer" }];
    }

    function test_directionKeepsToggleAnchored(data) {
        const group = fixture[data.side];
        const before = group.mapToItem(tests, toggleX(group), 10);
        mouseMove(group, toggleX(group), 10);
        tryCompare(group, "expanded", true);
        tryCompare(group, "width", data.side === "leftDrawer" ? 98 : 54);
        const after = group.mapToItem(tests, toggleX(group), 10);
        compare(after.x, before.x);
        compare(after.y, before.y);
        compare(fixture[data.side === "leftDrawer" ? "rightDrawer" : "leftDrawer"].expanded, false);
    }

    function test_popupHoldsGroupUntilDismissed() {
        const group = fixture.leftDrawer;
        mouseMove(group, toggleX(group), 10);
        tryCompare(group, "width", 98);
        group.holdOpen = true;
        mouseMove(tests, 320, 280);
        compare(group.expanded, true);
        group.holdOpen = false;
        tryCompare(group, "expanded", false);
        tryCompare(group, "width", 20);
    }

    function test_activeToggleDoesNotMoveExpandedIslands_data() {
        return [
            { tag: "left-first", side: "leftDrawer", child: "firstIsland", full: 98, compact: 54 },
            { tag: "left-second", side: "leftDrawer", child: "secondIsland", full: 98, compact: 64 },
            { tag: "right", side: "rightDrawer", child: "rightIsland", full: 54, compact: 54 }
        ];
    }

    function test_activeToggleDoesNotMoveExpandedIslands(data) {
        const group = fixture[data.side];
        const island = fixture[data.child];
        group.pinned = true;
        tryVerify(() => group.progress === 1);
        compare(group.width, data.full);
        const parentBefore = island.parent;
        const position = island.mapToItem(tests, 0, 0);
        const siblings = parentBefore.children.length;
        mouseClick(island, 10, 10);
        compare(island.active, true);
        wait(250);
        compare(group.width, data.full);
        compare(island.mapToItem(tests, 0, 0), position);
        compare(island.parent, parentBefore);
        compare(parentBefore.children.length, siblings);
        mouseClick(island, 10, 10);
        compare(island.active, false);
        compare(island.mapToItem(tests, 0, 0), position);
        mouseClick(island, 10, 10);
        group.pinned = false;
        mouseMove(tests, 320, 280);
        tryVerify(() => group.progress === 0);
        compare(group.width, data.compact);
        compare(island.opacity, 1);
        compare(island.enabled, true);
        compare(island.parent, parentBefore);
        compare(parentBefore.children.length, siblings);
    }

    function test_collapsedActiveIslandDoesNotRevealGroup() {
        const group = fixture.leftDrawer;
        const island = fixture.secondIsland;
        island.active = true;
        tryCompare(group, "width", 64);
        mouseMove(island, 10, 10);
        wait(250);
        compare(group.expanded, false);
        compare(fixture.firstIsland.enabled, false);
        mouseClick(island, 10, 10);
        compare(island.active, false);
        tryCompare(group, "width", 20);
    }

    function test_multipleActiveIslandsAndExternalChanges() {
        const group = fixture.leftDrawer;
        fixture.firstIsland.active = true;
        fixture.secondIsland.active = true;
        tryCompare(group, "width", 98);
        compare(group.expanded, false);
        compare(fixture.firstIsland.opacity, 1);
        compare(fixture.secondIsland.opacity, 1);
        fixture.firstIsland.visible = false;
        tryCompare(group, "width", 64);
        fixture.secondIsland.width = 60;
        tryCompare(group, "width", 84);
        fixture.secondIsland.active = false;
        tryCompare(group, "width", 20);
    }

    function test_activeIslandsStayVisibleDuringClosingAndReopening() {
        const group = fixture.leftDrawer;
        group.pinned = true;
        tryVerify(() => group.progress === 1);
        fixture.firstIsland.active = true;
        group.pinned = false;
        wait(60);
        verify(group.progress > 0 && group.progress < 1);
        compare(fixture.firstIsland.opacity, 1);
        verify(fixture.secondIsland.opacity > 0 && fixture.secondIsland.opacity < 1);
        group.pinned = true;
        tryVerify(() => group.progress === 1);
        compare(group.width, 98);
        compare(fixture.firstIsland.x, 0);
        compare(fixture.secondIsland.x, 34);
    }

    function test_hiddenChildrenAndChangingWidth() {
        const group = fixture.leftDrawer;
        group.pinned = true;
        tryCompare(group, "width", 98);
        fixture.firstIsland.visible = false;
        tryCompare(group, "width", 64);
        fixture.secondIsland.width = 60;
        tryCompare(group, "width", 84);
        fixture.secondIsland.visible = false;
        tryCompare(group, "width", 20);
        fixture.firstIsland.visible = true;
        tryCompare(group, "width", 54);
    }
}
