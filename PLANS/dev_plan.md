# DevPlan 

## Overview 

This is a project to build a series of demo apps.  The objective is to build
TUI (Text UI) apps with Elixir using the TermUI Framework.  

- TermUI Documentation: https://hexdocs.pm/term_ui/readme.html 
- TermUI Source Repo: https://github.com/pcharbon70/term_ui

TermUI Usage Rules can be found in Rules.md and by reading RULES/term_ui.md

This is a learning exercise to see how these frameworks work with Claude.

## Launching the Demo Apps 

We will build a series of demo apps, each with an appname.  Each demo app should be
launched from  a mix task (eg mix zing.launch.APPNAME).

## Development Plan 

**Phase 1: A Hello World App**

- Build a hello world app with appname "p1_hworld"
- The modules for this app should be namespaced so as to not collide with follow-on apps. 
- I do not anticipate that this app will use any cross-app shared components.
- The app should simply display the text "HELLO WORLD" 
- Under that there should be a line that says "Counter: 0" 
- Under that there should be a 'help line' which says "Use left/right to increment/decrement, q to quit". 
- Other key input should be ignored.
- The behavior of the app is described by the 'help line'
- Please create the app, the launcher task, and tests for both the app and the
  mix task.  Make sure to write clear and comprehensive documentation for all
  modules and functions.

**Phase 2: A Yazi-Like file browser**

I'd like a file-browsing app that includes a subset of features from the Yazi
TUI application. 

  1. Just the basic Miller columns navigation (parent/current/preview)
  2. Navigate up and down in the filesystem hierarchy with hotkeys
  3. No file operations (copy, move, delete)?
  4. No Search/filter
  5. File previews (text files, directories)
  6. Status bar with file info

  These keybindings are most important:
  - j/k - move down/up
  - up/down - move down/up
  - h/l - go to parent/enter directory
  - left/right - go to parent/enter directory
  - q - quit

- This app should have the appname "p2_filepane"
- The modules for this app should be namespaced so as to not collide with follow-on apps. 
- I do not anticipate that this app will use any cross-app shared components.
- The behavior of the app is described above
- The app should span the full terminal width, and should respond to screen resize events
- Please create the app, the launcher task, and tests for both the app and the
  mix task.  Make sure to write clear and comprehensive documentation for all
  modules and functions.

**Phase 3: A NeoTree-Like file browser**

I'd like a file-browsing app that includes a subset of features from the
NeoTree file browser.  This file browser is a Neovim Plugin.  The source is at
https://github.com/nvim-neo-tree/neo-tree.nvim.

The key feature of this file browser is a tree-like display that allows the
user to open and close folders and display files.  Here are the core things I'd
like.

  1. Basic tree navigation - open and close folders, display files, move the cursor up and down the tree.
  2. Navigate up and down in the filesystem hierarchy with hotkeys
  3. No file operations (copy, move, delete)?
  4. No Search/filter
  5. File previews (text files, directories)
  6. Status bar with file info

  These keybindings are most important:
  - j/k - move down/up
  - up/down - move down/up
  - h/l - go to parent/enter directory
  - left/right - go to parent/enter directory
  - o - open a folder 
  - c - close a folder 
  - q - quit

- This app should have the appname "p3_filetree"
- The modules for this app should be namespaced so as to not collide with follow-on apps. 
- I do not anticipate that this app will use any cross-app shared components.
- The behavior of the app is described above
- There should be icons in the file tree to indicate folder (open/closed state) and file type, as is done in NeoTree. 
- Please read the NeoTree documentation for filetree examples and hotkeys.
- The app should have two columns.  The left column is for the filetree.  The
  right column is for the file display.
- The left column width should be adjusted to the content width.  The right
  column should take the remainder of the terminal window.
- The app should span the full terminal width, and should respond to screen resize events
- Please create the app, the launcher task, and tests for both the app and the
  mix task.  Make sure to write clear and comprehensive documentation for all
  modules and functions.

