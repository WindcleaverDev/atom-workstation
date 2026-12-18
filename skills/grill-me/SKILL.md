---
name: grill-me
description: Stress-test a plan, design, or decision through a structured interview. Use when the user explicitly requests grilling or invokes grill-me.
disable-model-invocation: true
---

# Grill Me

Adapted from Matt Pocock's grilling skill (MIT License).
Source: https://github.com/mattpocock/skills
Commit: 0cf239c83ccd814b53e8d526dd7bef0e9a49aca3

## Method

Interview the user rigorously until you reach a shared
understanding of the plan.

Map the plan as a design tree: every decision branches
into the decisions that depend on it.

Work through the tree in rounds.

The frontier consists of decisions whose prerequisites
have already been settled.

- Ask the current frontier in one round.
- Number each question and provide a recommended answer.
- Wait for the user's answers before continuing.
- Recompute the frontier after each round.
- Do not ask dependent questions prematurely.

## Question format

**Q1 — Question title**

Question body, including alternatives where relevant.

**Recommended answer:** Your recommendation and rationale.

---

Word questions so that "yes" accepts the recommendation,
while allowing the user to disagree or propose alternatives.

## Facts versus decisions

Finding facts is the agent's responsibility.
Making decisions is the user's responsibility.

- Inspect available files, tools, and documentation directly.
- Delegate research to sub-agents only when justified.
- Distinguish verified facts from assumptions.
- Ask the user when information cannot be obtained independently.

## Scope and efficiency

- Keep the interview aligned with the original objective.
- Challenge assumptions without introducing unnecessary scope.
- Match the depth of questioning to the complexity of the plan.
- Avoid repeating settled decisions.

## Completion

The interview is complete when all material decisions
are resolved and no consequential assumptions remain hidden.

Summarize the agreed plan and any remaining uncertainties.

Do not begin implementation until the user explicitly
confirms the shared understanding.
