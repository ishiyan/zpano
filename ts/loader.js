// Custom ESM loader to resolve .js extensions and directory index imports
export async function resolve(specifier, context, nextResolve) {
    try {
        return await nextResolve(specifier, context);
    } catch (err) {
        if (err.code === 'ERR_MODULE_NOT_FOUND' && !specifier.endsWith('.js') && !specifier.endsWith('.json')) {
            try {
                return await nextResolve(specifier + '.js', context);
            } catch {
                // fall through
            }
        }
        if (err.code === 'ERR_UNSUPPORTED_DIR_IMPORT') {
            const indexPath = specifier.endsWith('/') ? specifier + 'index.js' : specifier + '/index.js';
            return nextResolve(indexPath, context);
        }
        throw err;
    }
}
