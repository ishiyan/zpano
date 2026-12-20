/** Describes the RSI NET outputs in display order. */
export enum RsiNetOutput {
    /** Unsmoothed normalized gain/loss imbalance. */
    MYRSI = 0,
    /** Kendall tau-a of recent MyRSI values against time. */
    NET = 1,
}
