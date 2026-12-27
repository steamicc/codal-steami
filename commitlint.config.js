// Same commit format as the STeaMi libraries (arduino-steami-lib,
// micropython-steami-lib): English, a capital letter and a final period.
// Example: "fix(makefile): Clone the samples from steamicc."
module.exports = {
  extends: ['@commitlint/config-conventional'],
  parserPreset: {
    parserOpts: {
      issuePrefixes: ['#'],
    },
  },
  rules: {
    'subject-case': [2, 'always', ['sentence-case']],
    'subject-full-stop': [2, 'always', '.'],
    'header-max-length': [2, 'always', 78],
    'scope-enum': [2, 'always', ['makefile', 'devcontainer', 'workspace', 'ci', 'docs', 'deps']],
    'type-enum': [
      2,
      'always',
      [
        'build',
        'chore',
        'ci',
        'docs',
        'feat',
        'fix',
        'perf',
        'refactor',
        'revert',
        'style',
        'test',
        'tooling',
      ],
    ],
    'body-max-line-length': [1, 'always', 100],
  },
};
