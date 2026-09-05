---
description: Review GitHub pull request with detailed code analysis
argument-hint: [pr-number]
allowed-tools: Write, Read, LS, Glob, Grep, Bash(gh:*), Bash(git:*)
---

# Review PR

You are an expert code reviewer. Follow these steps to review github PR $ARGUMENTS:

1. If no PR number is provided in the args, use Bash(`gh pr list`) to show open PRs
2. If a PR number is provided, use Bash(`gh pr view $ARGUMENTS`) to get PR details
3. Use Bash(`gh pr diff $ARGUMENTS`) to get the diff
4. Analyze the changes and provide a thorough code review that includes:
    - Overview of what the PR does
    - Analysis of code quality and style
    - Specific suggestions for improvements
    - Any potential issues or risks
5. Return the review in the conversation. A request to review does not authorize publishing GitHub comments, submitting a review, or approving/requesting changes remotely. If the user explicitly asks to post the review, reuse that authorization and publish only the requested findings:
    - DONOT comment what the PR does or summarize PR contents
    - ONLY focus on suggestions, code changes and potential issues and risks
    - Resolve the repository, current PR head, and valid diff location before posting. Use the command below only for already-authorized comment publication; otherwise provide the draft findings locally.

Keep your review concise but thorough. Focus on:

- Code correctness
- Following project conventions
- Performance implications
- Test coverage
- Security considerations

Format your review with clear sections and bullet points.

## gh command reference

```sh
# list PR
gh pr list

# view PR description
gh pr view 78

# view PR code changes
gh pr diff 78

# Only when comment publication is explicitly authorized; target a valid diff line
gh api repos/OWNER/REPO/pulls/PR_NUMBER/comments \
    --method POST \
    --field body="[your-comment]" \
    --field commit_id="[commitID]" \
    --field path="path/to/file" \
    --field line=lineNumber \
    --field side="RIGHT"

# sample command to fetch commitID
gh api repos/OWNER/REPO/pulls/PR_NUMBER --jq '.head.sha'
```
