---
name: hf-search
type: tool
command: ./hf-search.nu

description: Searches Hugging Face models by query and returns model listings. Use to discover available models (e.g. GGUF variants of a base model) before local LLM setup.
category: Engineering
subcategory: HuggingFace
parameters:
  query:
    type: string
    description: Search query string
keywords: huggingface, hf, models, search, ai
related: hf-fetch
---
**Search Hugging Face models.**

Searches Hugging Face models by query and returns model listings. Use to discover available models (e.g. GGUF variants of a base model) before local LLM setup.

**Parameters:**
- `query` — search query string

**Examples:**
`hf-search(query="Qwen GGUF")` finds GGUF variants of a base model. `hf-search(query="Llama 3.2")` searches by model family name.

**Output:** markdown table columns: `rank`, `id`, `downloads`, `likes`, `pipeline`, `tags`, `created_at`, `modelId` — one model per row. `rank` is a 1-based row position (1 = top; the API is sorted by downloads desc, so rank 1 is the most-downloaded match). `pipeline` is empty when the API omits `pipeline_tag` (common for LoRA/adapter repos).
