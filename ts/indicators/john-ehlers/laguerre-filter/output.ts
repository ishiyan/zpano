/** Enumerates outputs of Ehlers' LaguerreFilter. */
export enum LaguerreFilterOutput {
    /** Five-tap weighted Laguerre filter: (L0 + 4*L1 + 6*L2 + 4*L3 + L4) / 16. */
    Value = 0,
    /** Companion L0 Ultimate Smoother stage. */
    UltimateSmoother = 1,
}
