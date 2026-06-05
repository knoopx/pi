---
name: hf-fetch
type: tool
command: ./hf-fetch.nu

description: "Fetches full metadata for a Hugging Face model repository and returns model details. Use when checking model architecture, size, or compatibility before local LLM setup."
category: Engineering
subcategory: HuggingFace
parameters:
  repo:
    type: string
    description: Model repository ID (e.g. "meta-llama/Llama-3.2-1B-Instruct")
keywords: huggingface, hf, model, metadata, details, repository
related: hf-search
---
Fetch full metadata for a Hugging Face model repository.

## Usage

`hf-fetch(repo="meta-llama/Llama-3.2-1B-Instruct")`
`hf-fetch(repo="mistralai/Mistral-7B-Instruct-v0.3")`

## Output

Transposed markdown table `field` | `value` — one row per repository field (fields are row labels, values as-is; empty values stay empty). Rows in field order: `repo`, `author`, `downloads`, `likes`, `pipeline_tag`, `library_name`, `gated`, `private`, `disabled`, `sha`, `created_at`, `last_modified`, `used_storage_bytes`, `used_storage_gb`, `architecture`, `context_length`, `gguf_total`, `total_file_size_bytes`, `total_file_size_gb`, `license`, `base_model`, `tags`, `siblings_count`, `siblings`, `gguf_files`

- `pipeline_tag` is empty when the API response omits it (common for LoRA/adapter repos)
- `library_name` is empty when the API response omits it
- `base_model`, `tags`, `siblings`, and `gguf_files` are comma-joined lists

## Rules

- Output is a transposed markdown table: two columns `field` | `value`, one row per field (single repository per call)

