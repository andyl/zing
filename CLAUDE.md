# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Zing is an Elixir learning project focused on building Text UI (TUI) demo applications using the TermUI framework. The objective is to explore how TermUI works by building a series of progressively complex demo apps, each namespaced separately to avoid collisions.

## Essential Commands

### Development
```bash
# Get dependencies
mix deps.get

# Compile the project
mix compile

# Run formatter
mix format

# Get help on available mix tasks
mix help

# Get help on a specific task
mix help <task_name>
```

### Testing
```bash
# Run all tests
mix test

# Run a specific test file
mix test test/my_test.exs

# Run a specific test by line number
mix test test/my_test.exs:123

# Limit failed tests shown
mix test --max-failures n

# Run only tagged tests
mix test --only tag_name
```

### Launching Demo Apps
Each demo app is launched via a mix task:
```bash
mix zing.launch.<appname>
```

Example for Phase 1 Hello World app:
```bash
mix zing.launch.p1_hworld
```

## Architecture & Key Patterns

### Project Structure
- **lib/zing.ex** - Main module (currently minimal)
- **PLANS/** - Development plans for each phase
- **RULES/** - Usage rules for dependencies (Ash, Igniter, TermUI, Elixir/OTP)
- **test/** - Test files

### Demo App Architecture
Each demo app follows these conventions:
- **Namespace isolation** - Each app uses its own namespace (e.g., `Zing.P1.HWorld`) to prevent collision with other demo apps
- **No shared components** - Initially, apps are self-contained without cross-app dependencies
- **Mix task launcher** - Each app has a dedicated `mix zing.launch.<appname>` task
- **Comprehensive testing** - Each app includes tests for both the app logic and the mix task

### TermUI (The Elm Architecture)
All TUI apps use TermUI framework which implements The Elm Architecture pattern:

**Required callbacks:**
- `init/1` - Initialize state
- `event_to_msg/2` - Convert terminal events to domain messages (returns `{:msg, msg}`, `:ignore`, or `:propagate`)
- `update/2` - Handle messages and return `{new_state, commands}` (pure function)
- `view/1` - Render state to a render tree

**Basic structure:**
```elixir
defmodule MyApp do
  use TermUI.Elm

  def init(_opts), do: %{initial_state}
  def event_to_msg(%Event.Key{key: :enter}, _state), do: {:msg, :submit}
  def event_to_msg(_event, _state), do: :ignore
  def update(:submit, state), do: {state, [:quit]}
  def view(state), do: stack(:vertical, [...])
end

# Launch with:
TermUI.Runtime.run(root: MyApp)
```

**Event types:** `Event.Key`, `Event.Mouse`, `Event.Focus`, `Event.Resize`, `Event.Paste`, `Event.Tick`

### Key Dependencies

**Igniter** - Code generation and project patching framework using AST manipulation
- Use for creating modules, modifying config, managing dependencies
- See RULES/igniter.md for detailed patterns

**Ash** - Declarative framework for building Elixir applications
- Resources and domains at the center
- Use code interfaces on domains, not direct Ash calls
- See RULES/ash.md for patterns

**TermUI** - Direct-mode Terminal UI framework
- Always use The Elm Architecture pattern
- See RULES/term_ui.md for comprehensive usage rules

## Important Development Rules

### Elixir Patterns (from RULES/usage_rules_elixir.md)
- Use pattern matching over conditional logic
- Prefer multiple function clauses over complex conditionals
- Use `{:ok, result}` / `{:error, reason}` tuples for fallible operations
- Use `with` for chaining operations that return tagged tuples
- No `return` statement - last expression is always returned
- Predicate functions end with `?`, not prefixed with `is_`
- Use `dbg/1` for debugging

### Critical Don'ts
- Don't use `String.to_atom/1` on user input (memory leak)
- Don't use `Enum` on large collections when `Stream` is appropriate
- Don't use brackets to index lists - use pattern matching or `Enum`
- Prepend to lists with `[new | list]`, not `list ++ [new]`

## Current Development Status

**Phase 1: Hello World App** (in progress)
- App name: `p1_hworld`
- Displays "HELLO WORLD"
- Counter with left/right arrow keys to increment/decrement
- Help line: "Use left/right to increment/decrement, q to quit"
- See PLANS/dev_plan.md for details

## Reference Documentation

**RULES.md** - Central index of all usage rules for dependencies
**PLANS/dev_plan.md** - Detailed development plan for all phases
**RULES/term_ui.md** - Comprehensive TermUI usage patterns (22KB)
**RULES/ash.md** - Ash framework patterns (37KB)
**RULES/igniter.md** - Igniter code generation patterns
**RULES/usage_rules_elixir.md** - Elixir core patterns
**RULES/usage_rules_otp.md** - OTP patterns
