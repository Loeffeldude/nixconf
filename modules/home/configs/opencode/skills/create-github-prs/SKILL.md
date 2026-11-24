---
name: create-github-prs
description: Guidelines and tips for creating good PR descriptions
---

# How to write a good PR description

A PR description should not just be a list of changes made it should give contetxt about business decisions and design decisions made however keep the following things in mind:

## Know your audience

A PR description should never assume knowledge about implementation details inside of the PR. Do not assume concepts, classes, decisions, etc.
are known just because you came across them during your implementation. Your PR description should be for a different person that has **no across to your transcript**

## Avoid AI writing tropes

Avoid long lists and em dashes. Do not state what it isn't state what it is. Do not, for example, write: "It computes the array from memory, not the DB". Even if you changed the implementation in the course of YOUR transcript the reader of the PR does not know.

## Use easy and human language

Avoid long sentence, confusing jargoon and long negated complicated sentence. It should be easy to digest and read.

## Keep the PR template in the repo or Org

Please always keep the PR template of the org or repo. Please check before writing your PR if the repo or org provides a template.
