import { defineConfig } from 'vitest/config';
import { AngularDomVitestPlugin } from './vitest.angular-plugin';

export default defineConfig({
    test: {
        projects: [
            {
                test: {
                    name: 'node',
                    environment: 'node',
                    include: ['src/**/*.test.ts', 'src/**/*.spec.ts'],
                    exclude: ['src/**/*.dom.test.ts', 'src/**/*.dom.spec.ts'],
                },
            },
            {
                plugins: [AngularDomVitestPlugin()],
                test: {
                    name: 'dom',
                    environment: 'jsdom',
                    include: ['src/**/*.dom.test.ts', 'src/**/*.dom.spec.ts'],
                    setupFiles: ['./vitest.dom.setup.ts'],
                },
            },
        ],
    },
});
