{
  xdg.configFile."gtk-4.0/gtk.css".text =
    # css
    ''
      /* Slightly translucent Adwaita sidebar (~90% effective opacity) for Blur My Shell.
       *
       * GTK4 composites child widgets over the root window background, so the window
       * behind an uncollapsed sidebar must also be translucent for Blur My Shell to
       * show through:
       *   effective_alpha = 1 - (1 - 0.85) * (1 - 0.33) ≈ 0.90 (90%)
       */
      :root {
        --window-bg-alpha: 85%;
        --sidebar-tint-alpha: 33%;
        --sidebar-scrolled-bar-alpha: 75%;
      }

      /* Keep Ghostty (.window), standalone dialogs, and fullscreen windows unaffected. */
      window.background:not(.window):not(.dialog):not(.messagedialog):not(.fullscreen) {
        background-color: color-mix(in srgb, var(--window-bg-color) var(--window-bg-alpha), transparent);
      }

      /* Apps like Nautilus apply .view directly on the root window. */
      window.background.view:not(.window):not(.dialog):not(.messagedialog):not(.fullscreen) {
        background-color: color-mix(in srgb, var(--view-bg-color) var(--window-bg-alpha), transparent);
      }

      /* Sidebar panes (AdwNavigationSplitView / AdwOverlaySplitView) and file chooser sidebars. */
      .sidebar-pane,
      filechooser placessidebar {
        background-color: color-mix(in srgb, var(--sidebar-bg-color) var(--sidebar-tint-alpha), transparent);
      }

      .sidebar-pane:backdrop,
      filechooser placessidebar:backdrop {
        background-color: color-mix(in srgb, var(--sidebar-backdrop-color) var(--sidebar-tint-alpha), transparent);
      }

      /* Keep sidebar header/bottom bars translucent even outside AdwToolbarView or when scrolled. */
      .sidebar-pane headerbar:not(.raised),
      .sidebar-pane headerbar:not(.raised):backdrop {
        background-color: transparent;
        box-shadow: none;
      }

      .sidebar-pane toolbarview > .top-bar.raised,
      .sidebar-pane toolbarview > .bottom-bar.raised {
        background-color: color-mix(in srgb, var(--headerbar-bg-color) var(--sidebar-scrolled-bar-alpha), transparent);
      }

      .sidebar-pane toolbarview > .top-bar.raised:backdrop,
      .sidebar-pane toolbarview > .bottom-bar.raised:backdrop {
        background-color: color-mix(in srgb, var(--headerbar-backdrop-color) var(--sidebar-scrolled-bar-alpha), transparent);
      }

      /* Keep the content pane opaque, and prevent collapsed navigation pages from bleeding through. */
      .content-pane,
      navigation-split-view > navigation-view > navigation-view-page {
        background-color: var(--window-bg-color);
      }

      window.view .content-pane,
      window.view navigation-split-view > navigation-view > navigation-view-page {
        background-color: var(--view-bg-color);
      }

      /* Keep middle panes opaque in three-pane layouts. */
      :not(.isolated) > .content-pane :not(.isolated) > .sidebar-pane,
      :not(.isolated) > .sidebar-pane :not(.isolated) > .content-pane {
        background-color: var(--secondary-sidebar-bg-color);
      }

      :not(.isolated) > .content-pane :not(.isolated) > .sidebar-pane:backdrop,
      :not(.isolated) > .sidebar-pane :not(.isolated) > .content-pane:backdrop {
        background-color: var(--secondary-sidebar-backdrop-color);
      }
    '';
}
