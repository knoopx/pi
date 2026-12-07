import tseslint from "typescript-eslint";

export default tseslint.config(
  // Standalone config object: flat-config global ignores (patterns paired
  // with other keys do not ignore files globally).
  { ignores: ["**/dist/**", "**/coverage/**"] },
  ...tseslint.configs.recommended,
  {
    rules: {
      "@typescript-eslint/no-unused-vars": [
        "error",
        { varsIgnorePattern: "^_", argsIgnorePattern: "^_" },
      ],
    },
  },
);
