## Summary

<!-- What changed, and why? -->

## Related issue

<!-- e.g. Closes #7, or "None" -->

## Type of change

- [ ] Bug fix
- [ ] New feature
- [ ] Breaking change
- [ ] Docs / maintenance

## Tests

```sh
make check   # StyLua lint + lua-language-server typecheck + mini.test suite
```

<!-- Optional: make test-one MODULE=<name>, nvim -u repro/repro.lua -->

## Checklist

- [ ] StyLua passes (`make lint`, and `make format` was run if needed)
- [ ] Tests were added or updated and `make test` passes
- [ ] Docs were updated (`README.md` and `doc/build.txt`, if applicable)
- [ ] `CHANGELOG.md` was updated
