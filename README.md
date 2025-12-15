# Zing

This is a throwaway app to experiment building TermUI apps with Claude.

There are three sub-apps:
1. Hello World 
2. Yazi-like file browser 
3. Neotree-like file browser

It took me about an hour to build these apps, consuming about ~120K tokens. 

NB Claude API pricing: $3/M input tokens,  $15M output tokens.  

## How I built the apps:

- create a new elixir app (`mix new zing`) 
- add the dependencies you see in `mix.exs`
- run 'mix usage_rules ... --all' to generate RULES
- write PLANS/dev_plan.md 
- run 'claude /init' 
- let claude follow the dev_plan, phase by phase

The results were good!  The filetree browser has residual garbage characters -
I left them in so you can see an example of Claude's one-shot app generation.

## My Platform

- Ubuntu 24.04 
- Ghostty
- Elixir 1.19.4 
- Erlang 28.3 

## Running the Demo Apps

- Clone this repo 
- mix deps.get 
- mix compile 
- mix zing.launch.p1_hworld 
- mix zing.launch.p2_filepane
- mix zing.launch.p3_filetree

## TermUI 

https://github.com/pcharbon70/term_ui 

