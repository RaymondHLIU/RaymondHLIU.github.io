# Homepage update preflight

For every requested homepage edit (even if unrelated to publications), run
`ruby scripts/validate_publications.rb` before editing. For each pending link it
prints, search the web by the full title and first author, including public
ICLR proceedings, OpenReview and arXiv. Open the candidate and verify public
access, title and author list; reject anonymous, private or ambiguous matches.
Prefer the official paper over a public preprint.

For verified matches, link only the existing title in `_data/publications.yml`
in the same change. Do not add a new entry, change acceptance status, or post
news for a link fix. Leave unresolved items pending and report lookup errors.
Respect narrower instructions and never publish without approval.

Follow MAINTENANCE.md. Explicit user order overrides venue and track sorting.
Apply confirmed corresponding authors to the entire specified scope, never
by author position. Check the rendered marks and order against the request.
Run the documented build and validators before submitting.
