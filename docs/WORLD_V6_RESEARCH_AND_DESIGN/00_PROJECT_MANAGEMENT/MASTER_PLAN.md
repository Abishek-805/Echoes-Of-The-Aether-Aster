# World V6 research and design initiative

## Mission

Build an evidence-based, original, technically achievable world-design package for *Echoes of the Aether: Aster*. Preserve the approved V2 canon and use V4/V5 as proposals to critique and improve, not as unquestionable truth. The output must distinguish research findings, gameplay observations, interpretation, and new proposals.

## Working rules

- The existing Godot project and approved lore remain the foundation.
- No production-source edits during this research and design phase. Source changes made immediately before this initiative are recorded at the baseline commit.
- No claim of direct play, video viewing, completeness, performance, or enjoyment without evidence.
- Prefer primary sources, academic work, official documentation, and clearly attributed developer material. Record access dates and limitations.
- Do not copy copyrighted maps, art, assets, or long passages.
- Treat approved double jump and air shooting as current requirements. Wall jump and wall slide remain unresolved; do not silently canonize either.
- The continuous-world target is geographical and physically traversable, not a node graph presented as a map.
- Keep design specifications provisional until built and physically played.

## Phases and gates

1. **Repository baseline and audit.** Confirm revision, working tree, implementation status, source architecture, canon conflicts, and test evidence.
2. **Research coverage.** Build a sourced game catalogue, case studies, academic/developer research, player friction and failure analysis. Track coverage and exclusions rather than claim to analyze every game.
3. **Synthesis and originality.** Derive principles and opportunities from evidence; have independent reviewers challenge similarity, scope, and unsupported conclusions.
4. **Master geography.** Define how the sanctuary was formed, what infrastructure does, how regions relate, and how persistent world states alter routes.
5. **Playable construction.** Specify region terrain, routes, platform geometry, puzzle mechanisms, encounters, ecology, landmarks, and construction data with stable IDs.
6. **Adversarial review.** Review geography/progression, player experience/mechanics, then originality/technical feasibility; revise identified weaknesses.
7. **Validation and handoff.** Run data/static checks where appropriate, record physical playtests still required, prioritize production tasks, and maintain explicit gaps.

## Completion standard

The package is a design and production reference, not a claim that the game is complete or enjoyable. A region is not validated until the actual Aster controller traverses it and its systems are played. Final acceptance criteria are listed in `10_VALIDATION/ACCEPTANCE_CRITERIA.md` as that work is produced.

## Initial revision

- Repository: `Echoes-Of-The-Aether-Aster`
- Baseline commit: `899c29adf17d30f758035f7a381730d52cfe2ac5`
- Branch under active development: `codex/aster-production`
- User requested pushes to `main`; the baseline is also pushed there.
- Baseline contracts: 24/24 passed; physical opening integration passed after the Echo-drop update.
- Detailed audit is being written under `01_REPOSITORY_AUDIT/`.
