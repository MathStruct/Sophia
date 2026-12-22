// What is particular to Sophia; everything the MathStruct sites share is in the engine
// (https://github.com/MathStruct/Icosahedrite, whose engine/src/lib/site.ts documents the options).
//
// The content directory is the repository root (see build.sh): the whole repository is the vault,
// so the per-file design notes next to the Rust and Julia sources are published alongside
// `vault/`, and `[[wikilinks]]` between them resolve exactly as they do in Obsidian.
export default {
  pageTitle: "Sophia",
  baseUrl: "mathstruct.org/Sophia",
  ignorePatterns: [
    // the site generator itself lives inside the vault
    "site",
    // repository documentation; the site has its own landing page (index.md)
    "README.md",
    "AGENTS.md",
    "CONTRIBUTING.md",
    // working material (the prompts used while drafting the vault), not part of the design
    "meta",
    // sources and manifests: every .rs/.jl has a .md sibling that *is* published
    "**/*.rs",
    "**/*.jl",
    "**/*.toml",
    "Cargo.lock",
    "target",
    "templates",
  ],
  // Formulas are written in Typst (the vault uses wypst). Each one is offered to Typst first;
  // anything Typst rejects falls through to KaTeX, so a stray LaTeX formula still renders.
  math: ["typst", "katex"],
  footerLinks: {
    "Source on GitHub": "https://github.com/MathStruct/Sophia",
    MathStruct: "https://mathstruct.org/",
  },
  // The explorer's top level is `markdown` (the notes), `src` (Julia) and `crates` (Rust): prose
  // first, then the per-file notes, instead of alphabetically.
  folderOrder: ["markdown", "src", "crates"],
  // a giscus comment thread on every page (GitHub Discussions, category Announcements)
  comments: {
    repo: "MathStruct/Sophia",
    repoId: "R_kgDOUROejA",
    category: "Announcements",
    categoryId: "DIC_kwDOUROejM4DJXC8",
  },
}
