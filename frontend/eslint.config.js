// Análisis estático del frontend (RNF-06): `npm run lint`.
// Reglas: las recomendadas de ESLint y de TypeScript, las de hooks de React (lo que más errores silenciosos da) y las
// de accesibilidad de JSX (RNF-07; complementan a axe, que corre en los E2E sobre la página ya pintada).
import js from '@eslint/js';
import globals from 'globals';
import tseslint from 'typescript-eslint';
import reactHooks from 'eslint-plugin-react-hooks';
import jsxA11y from 'eslint-plugin-jsx-a11y';

export default tseslint.config(
  { ignores: ['dist', 'node_modules', 'playwright-report', 'test-results', 'coverage'] },

  js.configs.recommended,
  ...tseslint.configs.recommended,
  jsxA11y.flatConfigs.recommended,

  {
    files: ['**/*.{ts,tsx}'],
    languageOptions: { globals: { ...globals.browser } },
    plugins: { 'react-hooks': reactHooks },
    rules: {
      // Una variable que empieza con _ está sin usar a propósito (por ejemplo, para quitar una clave de un objeto).
      '@typescript-eslint/no-unused-vars': ['error', { varsIgnorePattern: '^_', argsIgnorePattern: '^_', ignoreRestSiblings: true }],
      // Los <label> de las opciones llevan el texto dentro de <span><strong>…</strong></span>: más hondo de lo que la
      // regla mira por omisión (2 niveles) y la daba por sin texto.
      'jsx-a11y/label-has-associated-control': ['error', { assert: 'either', depth: 5 }],
      // Solo las dos reglas clásicas de hooks. El conjunto «recommended» de la v7 trae además reglas del compilador de
      // React (purity, refs, set-state-in-effect…) que piden reescribir código que funciona y que no usamos.
      'react-hooks/rules-of-hooks': 'error',
      'react-hooks/exhaustive-deps': 'warn',
    },
  },

  // Pruebas: Vitest con globales (describe, it, expect…) y Testing Library.
  {
    files: ['**/*.test.{ts,tsx}', 'src/pruebas/**'],
    languageOptions: { globals: { ...globals.browser, ...globals.node } },
  },

  // Herramientas que corren en Node, no en el navegador.
  {
    files: ['*.config.{js,ts}', 'e2e/**'],
    languageOptions: { globals: { ...globals.node } },
  },
);
