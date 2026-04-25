<!--
  Sync Impact Report
  Version change: 0.0.0 → 1.0.0 (MAJOR — initial ratification)
  Modified principles: N/A (initial creation)
  Added sections: Core Principles (6), Technology Stack, Quality Gates, Governance
  Removed sections: N/A
  Templates requiring updates:
    - .specify/templates/plan-template.md ✅ compatible (Constitution Check section exists)
    - .specify/templates/spec-template.md ✅ compatible (no constitution-specific references)
    - .specify/templates/tasks-template.md ✅ compatible (no constitution-specific references)
  Follow-up TODOs: none
-->

# PaulyCloud Blog Constitution

## Core Principles

### I. Privacy-First (NON-NEGOTIABLE)

- The site MUST NOT set cookies of any kind
- The site MUST NOT include analytics scripts, tracking pixels, or telemetry
- The site MUST NOT embed third-party widgets that collect visitor data
- The site MUST NOT use fingerprinting, local storage tracking, or beacon APIs
- All external resource loading MUST be evaluated for privacy implications
- The privacy policy (`content/privacy/index.md`) MUST accurately reflect
  actual site behavior at all times

**Rationale**: Visitor trust is the foundation of this blog. Zero data
collection is both an ethical commitment and a differentiator.

### II. Accessibility (WCAG 2.1 AA)

- All pages MUST meet WCAG 2.1 Level AA compliance
- Color contrast ratios MUST meet 4.5:1 for normal text, 3:1 for large text
- All images MUST have descriptive `alt` attributes
- Interactive elements MUST be keyboard-navigable with visible focus states
- Semantic HTML MUST be used over decorative markup (headings, landmarks,
  lists)
- Both light and dark mode MUST meet accessibility requirements

**Rationale**: An IT professional blog MUST be usable by everyone,
including those using assistive technologies.

### III. Minimal Custom Code

- Theme configuration (`config/_default/params.toml`) MUST be preferred
  over layout overrides
- Layout overrides in `layouts/partials/` MUST only be used when theme
  configuration cannot achieve the goal
- Custom CSS in `assets/css/custom.css` MUST be minimal and well-commented
- Custom JavaScript MUST NOT be added unless CSS alone cannot achieve
  the goal
- No external CSS frameworks or JavaScript libraries MUST be introduced
- Every custom override MUST include a comment explaining why the theme
  default was insufficient

**Rationale**: Minimizing custom code reduces maintenance burden and
ensures smooth theme upgrades.

### IV. Theme-First Development

- The Blowfish theme (Hugo module) is the design system — work within it
- New features MUST first be attempted via Blowfish configuration parameters
- Hugo template overrides MUST NOT modify theme source files directly
- `extend-head.html` and `extend-footer.html` are the designated extension
  points for custom additions
- Theme updates MUST NOT be blocked by incompatible customizations

**Rationale**: The Blowfish theme provides a tested, maintained design
system. Staying within its boundaries ensures long-term sustainability.

### V. Content Quality

- Blog content MUST focus on Microsoft Intune and endpoint management
- Technical claims MUST be verifiable against current Microsoft Learn
  documentation at https://learn.microsoft.com/en-us/
- Links to external documentation MUST be validated before publishing
- Posts MUST use correct Microsoft product names and terminology
- Content MUST be written in clear, professional English with proper
  grammar

**Rationale**: As a technical blog targeting IT professionals, accuracy
and credibility are essential to reader trust.

### VI. Security-Conscious

- The Hugo configuration MUST enforce HTTPS via `baseURL`
- External resources MUST use Subresource Integrity (SRI) attributes
  when available
- Hugo templates MUST NOT use `safeHTML` or `safeJS` without explicit
  justification
- No forms MUST submit data without appropriate protections
- The site MUST NOT expose server configuration, debug information, or
  sensitive file paths

**Rationale**: Even a static blog can have security vectors through
misconfigured templates, mixed content, or exposed metadata.

## Technology Stack

- **Static Site Generator**: Hugo (extended edition)
- **Theme**: Blowfish v2 (installed as Hugo module)
- **Hosting**: Azure Static Web Apps
- **Content Format**: Markdown with Hugo front matter
- **Configuration**: TOML files in `config/_default/`
- **Version Control**: Git (main branch)
- **CI/CD**: GitHub Actions → Azure Static Web Apps deployment
- **Package Management**: Go modules for Hugo theme

## Quality Gates

All changes MUST pass these gates before merging:

1. **Privacy Gate** — The compliance agent MUST confirm no tracking,
   cookies, or PII leakage has been introduced
2. **Security Gate** — The security agent MUST confirm no XSS vectors,
   mixed content, or exposed sensitive data
3. **Accessibility Gate** — New UI changes MUST be verified against
   WCAG 2.1 AA criteria
4. **Content Gate** — New blog posts MUST be reviewed by the doc-review
   agent for grammar and technical accuracy against Microsoft Learn
5. **Build Gate** — `hugo --gc` MUST complete without errors

## Governance

This constitution supersedes all other development practices for the
PaulyCloud blog project. All agents (orchestrator, security, compliance,
web-designer, doc-review) MUST verify their work against these principles.

- **Amendments**: Any principle change requires updating this file, bumping
  the version, and running consistency propagation across all templates
- **Versioning**: Follows semantic versioning — MAJOR for principle
  removal/redefinition, MINOR for additions, PATCH for clarifications
- **Compliance Review**: The orchestrator agent SHOULD delegate to
  specialist agents for principle verification before implementation
- **Conflict Resolution**: When principles conflict, Privacy-First (I)
  takes precedence, followed by Security (VI), then Accessibility (II)

**Version**: 1.0.0 | **Ratified**: 2026-04-25 | **Last Amended**: 2026-04-25
