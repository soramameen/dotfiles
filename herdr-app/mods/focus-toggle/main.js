import { View, div } from "gpui-kit";
import { run, layout, props, closeOverlay, checking, focused, panes } from "herdr";

const TARGETS = ["sidebar", "tabs"];

function findNode(node, id) {
  if (!node || typeof node !== "object") return null;
  if (node.id === id) return node;
  for (const child of node.children ?? []) {
    const hit = findNode(child, id);
    if (hit) return hit;
  }
  return null;
}

export default class FocusToggle extends View {
  init(_props, cx) {
    if (checking()) return;
    const tree = layout();
    const anyShown = TARGETS.some((id) => !findNode(tree, id)?.hidden);
    for (const id of TARGETS) run(anyShown ? "layout.hide" : "layout.show", { id });
    this.zoomFocusedPane(anyShown);
    const overlay = props()?.overlay;
    if (overlay) closeOverlay(overlay);
  }

  // Entering focus zooms the focused pane; leaving unzooms it. A lone pane can't zoom.
  zoomFocusedPane(entering) {
    const paneId = focused()?.pane;
    if (!paneId) return;
    const all = panes();
    const pane = all.find((p) => p.pane === paneId);
    if (!pane) return;
    const siblings = all.filter((p) => p.tab === pane.tab).length;
    if (entering && siblings > 1 && !pane.zoomed) run("pane.zoom", { pane: paneId });
    if (!entering && pane.zoomed) run("pane.zoom", { pane: paneId });
  }

  render() {
    return div();
  }
}
