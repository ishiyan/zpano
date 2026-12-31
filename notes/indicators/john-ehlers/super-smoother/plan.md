# Codex conversation

## User

Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan an entry on Ehlers' Super Smoother using readme/indicators/john-ehlers/super-smoother/description.md.”
Write output to `notes/indicators/john-ehlers/super-smoother/`.

## Assistant

I’ll read the skill and description, then check nearby planning examples.

## Activity

    $ cat readme/indicators/john-ehlers/super-smoother/description.md; ls -la readme/indicators/john-ehlers/super-smoother; ls notes/indicators/shared
    # SuperSmoother: research prototype master
    
    This is John F. Ehlers' **two-pole SuperSmoother**, book equation 3-3 and the first filter in “Predictive And Successful Indicators” (January 2014). The master file is `super-smoother.py`, class `SuperSmoother`. It is a causal, scalar, streaming low-pass filter with default critical period 10 bars. It is not the three-pole modified Butterworth filter described earlier in the book.
    
    ## Principles and physical analogy
    
    A smoothing filter should remove short-period fluctuations while introducing as little delay as practicable. The article begins with an electronic filter built from inductors and capacitors. In an analog circuit, stored magnetic and electric energy produces a second-order response; the maximally flat Butterworth response is a useful starting point. A normalized analog two-pole low-pass has
    
    $$H_a(s)=\frac{\omega_c^2}{s^2+\sqrt2\,\omega_cs+\omega_c^2},\qquad \omega_c=2\pi/L,$$
    
    with poles $s=-\omega_c/\sqrt2\pm i\omega_c/\sqrt2$. Mapping one-bar pole evolution into discrete time gives the exponentially damped rotating poles used below. This analog expression and pole interpretation explain the design; the exact recurrence, not a separately discretized analog circuit, is the implementation authority.
    
    The book explains that the digital Butterworth numerator adds delay. Ehlers first removes its delayed numerator terms, then adds a two-sample moving average to introduce a zero at Nyquist for a cost of half a bar. The result retains a recursive denominator with a sharper transition than a comparable short nonrecursive moving average.
    
    Daily closes are sampled values, not a continuous waveform. Nyquist is 0.5 cycles per bar, a two-bar period; one and two octaves below are four- and eight-bar periods. Ehlers describes short-period aliasing noise and recommends about 10 bars as a useful low-pass critical period. This filter attenuates short periods; it cannot reconstruct information already lost by sampling. The source's 12 dB/octave two-pole attenuation is an approximate filter-design description, with an additional exact Nyquist zero from the input average.
    
    For comparison, a symmetric $N$-element nonrecursive filter has lag $(N-1)/2$. Increasing an SMA's length adds lag and does not uniformly eliminate its stopband lobes. Recursive filtering uses feedback to obtain strong smoothing with a short state vector, while accepting frequency-dependent delay and possible transient overshoot.
    
    ## Full mathematical calculation
    
    Let $x_t$ be the current scalar, $y_t$ the output, and $L$ the critical cycle period in bars. With angles in radians, equation 3-3 becomes
    
    $$
    \begin{aligned}
    \beta &= \frac{\sqrt{2}\pi}{L},\\
    a &= e^{-\beta},\\
    c_2 &= 2a\cos\beta,\\
    c_3 &= -a^2,\\
    c_1 &= 1-c_2-c_3,\\
    y_t &= \frac{c_1(x_t+x_{t-1})}{2}+c_2y_{t-1}+c_3y_{t-2}.
    \end{aligned}
    $$
    
    The two poles are $a e^{\pm i\beta}$, inside the unit circle because $0<a<1$ for positive finite $L$. The transfer function of this recurrence is
    
    $$H_{SS}(z)=\frac{\frac{c_1}{2}(1+z^{-1})}{1-c_2z^{-1}-c_3z^{-2}}.$$
    
    At DC, $z=1$, numerator and denominator are both $c_1$, so the gain is 1: constant inputs are preserved once the declared initial state is included. At Nyquist, $z=-1$, the numerator is zero, suppressing an alternating two-bar component after its initial transient. This is the purpose of the two-element input average. It adds half a bar of linear-phase delay to the modified recursive Butterworth denominator.
    
    For a sinusoid of angular frequency $\omega=2\pi/T$, evaluate $H_{SS}(e^{i\omega})$. The gain is its magnitude; the phase is its argument. Group delay is $-d\arg H/d\omega$, so recursive-filter delay depends on frequency. The low-frequency group delay of this actual recurrence is
    
    $$\tau_{SS}(0)=\frac12+\frac{c_2+2c_3}{c_1}.$$
    
    At $L=10$, this recurrence gives a low-frequency group delay of about 1.825 bars. This derived expression is useful when comparing lag claims, but is not an extra calculation performed by `update`. The book and article give approximate lag descriptions; $L$ is a digital approximation's coefficient-setting critical period, not a guarantee of an exactly $-3$ dB discrete response at every small integer $L$.
    
    ## Configuration and exact startup
    
    | Parameter | Shortcut | Default | Valid values | Meaning |
    | --- | --- | ---: | --- | --- |
    | `period` | `P` | 10.0 | Finite real $L\ge2$ | Coefficient-setting critical period, measured in bars; fractional values are accepted. |
    
    There is no separate smoothing/window parameter. A period below about eight is a useful numerical boundary exercise but does not follow the source's practical short-cycle noise recommendation.
    
    The first finite sample $x_0$ sets $x_{-1}=y_{-1}=y_{-2}=x_0$. Evaluate the recurrence on **every** finite bar, including this first bar. Store those internal values without decimal rounding. The returned outputs for $t=0,1$ are NaN; at $t=2$ and later return the actual recurrence output. Thus `warmup_bars=2` and the first valid bar is bar 3, independent of `period`. `is_primed` becomes true on that third accepted update. This preserves the copied zpano SuperSmoother's seed and output-availability policy.
    
    The article/book equation does not mandate these seeds. AmiBroker's tip seeds its first two output array values from the first two raw values instead; the original EasyLanguage relies on platform histories. These conventions share the recurrence but differ in early outputs. With the shared closes, the master default first visible result is `92.7696354780799`.
    
    Persistent state is one prior input, two prior internal outputs, and an accepted-update counter. It is O(1) storage and O(1) work per update. Compute all terms from old history before shifting the output histories.
    
    ## Calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive scalar] --> B{NaN?}
        B -- Yes --> N[Return NaN; keep state]
        B -- No --> C{Finite?}
        C -- No --> E[Raise ValueError]
        C -- Yes --> D{First accepted bar?}
        D -- Yes --> S[Seed prior input and both outputs with current input]
        D -- No --> F[Compute equation 3-3 using prior state]
        S --> F
        F --> G[Shift histories and increment accepted count]
        G --> H{Count at least 3?}
        H -- No --> I[Return NaN; retain computed internal output]
        H -- Yes --> J[Return computed output]
    ```
    
    ## Precision, source equivalence, and porting contract
    
    All calculations use ordinary Python `float` (IEEE 754 binary64), `math.pi`, and `math.sqrt(2.0)`. Angles passed to `sin`, `cos`, and `tan` are radians. In printed EasyLanguage, trigonometric arguments are degrees: multiply by $\pi/180$ when converting. `x[N]` means the value $N$ bars earlier; it is a historical reference, not a forward array index.
    
    The user explicitly requested full-precision replacements for `1.414`, `.707`, and `3.14159`. Consequently this master reproduces the source **algorithm** with precise constants and the explicit standalone startup described here; it cannot also reproduce every decimal of a platform running the truncated literals. The supplied platforms have differing seeds and input availability. Their historical chart output is not a unique finite-sequence startup oracle. Source recurrences are independently evaluated with the same mathematical constants and declared startup in the accompanying tests.
    
    Do not round coefficients, differences, histories, or intermediate outputs. Serialization alone uses **15 significant decimal digits** (`.15g`), not 15 digits after the decimal point. A port should use a small relative/absolute numerical tolerance for floating-point comparison, for example $10^{-11}$ at ordinary price scales; bit-for-bit equality across different math libraries or fused multiply-add settings is not required. The tests check the complete NaN prefix and every usable output, rather than skipping dozens of bars as the copied legacy tests did.
    
    The indicator accepts one scalar input per `update`. The source examples use the close. It does not choose high/low/median automatically. Zero and negative finite samples are valid. A NaN sample returns NaN and leaves **all** state and priming counters unchanged; the next finite sample follows the preceding finite sample. This treats missing calls as omitted observations, not calendar gaps. Infinite inputs raise `ValueError` before any state is changed. Use `reset()` to clear the entire series state. A primed filter has an available output; its recursive transient need not have settled. Very large periods can approach binary64 coefficient-resolution limits even when they satisfy the finite-period validation.
    
    Each folder is self-contained. Its Python file includes the numeric classes it needs, the embedded 252 closes in `__main__`, and a standard-library-only generator. Numeric code above the fixture-tooling boundary is the code to port; AST parsing, file formatting, and command-line helpers do not belong in an indicator's runtime calculation.
    
    ## Confirmed reference data
    
    The user confirmed the following cases on 2026-10-20. There are 34 combinations across all three masters: 10 SuperSmoother, 12 Roofing, and 12 MESA Stochastic; each indicator is below the requested 64-case limit. Each expected array contains 252 positions aligned with the embedded `INPUT_CLOSE`.
    
    | Array suffix | Parameter values | What it tests |
    | --- | --- | --- |
    | `P2` | `period=2` | Nyquist-period lower boundary: valid coefficients and two hidden startup outputs. |
    | `P3` | `period=3` | Very short period: fast damping and reversal response. |
    | `P5` | `period=5` | Short-period smoothing: rapid response to price changes. |
    | `P8` | `period=8` | Two octaves below Nyquist: short-cycle noise suppression. |
    | `P10` | `period=10` | Article example and book recommendation: ten-bar SuperSmoother. |
    | `P10_5` | `period=10.5` | Fractional period: preserve real-valued coefficients without integer truncation. |
    | `P20` | `period=20` | Monthly-scale smoothing: stronger noise reduction and longer lag. |
    | `P40` | `period=40` | Book Roofing low-pass example: longer smoothing memory. |
    | `P80` | `period=80` | Long-period smoothing: sustained recursive memory. |
    | `P252` | `period=252` | Full-record-length period: long transient with unchanged priming count. |
    
    
    Run the streaming demonstration and regenerate the confirmed fixtures from this folder:
    
    ```bash
    python3 super-smoother.py
    python3 super-smoother.py --generate-reference-data
    python3 test_super_smoother.py
    ```
    
    The generator first writes and rereads Python expected arrays, verifies 252 values and exact serialized 15-digit precision, then propagates those saved values and identical two-line comments to Go, TypeScript, Rust, and Zig. It replaces only its marked generated section on reruns; copied input arrays remain intact. `__main__` embeds the closes and checks they equal the copied Python input before generation. Synthetic constant, ramp, and boundary tests supplement the market-data fixtures.
    
    | Language | File | Expected declaration / NaN |
    | --- | --- | --- |
    | Python | `test_testdata.py` | `EXPECTED_` plus suffix; list / `math.nan` |
    | Go | `testdata_test.go` | `expected` plus suffix; `[]float64` / `math.NaN()`; package `supersmoother` |
    | TypeScript | `testdata.ts` | `export const expected` plus suffix; `number[]` / `NaN` |
    | Rust | `testdata.rs` | `pub fn expected_` plus lowercase suffix; `Vec<f64>` / `f64::NAN` |
    | Zig | `testdata.zig` | `pub fn expected` plus suffix; `[252]f64` with `return` / `nan` |
    
    Decimal parameter points are underscores: 10.5 becomes `10_5`; booleans in suffixes are 0/1. Python suffixes follow `EXPECTED_P10`, `EXPECTED_LP10_HP48_PO2_ZM0`, or `EXPECTED_N20_LP10_HP48` as appropriate. Other-language fixture comments reproduce the Python descriptions and parameter names verbatim. The copied Rust inputs stay inside their `#[cfg(test)] pub mod testdata`; expected functions are at file scope. Use both scopes as needed in a port's tests.
    
    The accompanying tests extract original expressions from the supplied sources and compare every output against an independent batch calculation with precise constants and the specified startup. They also check the 15-digit Python values, all four translations including NaNs and comments, invalid parameters, reset behavior, and NaN state preservation. Source expressions are reproduced in this document; if source files are unavailable after copying the folder, the tests fall back to these code blocks.
    
    ## References and BibTeX
    
    - John F. Ehlers, *Cycle Analytics for Traders: Advanced Technical Trading Concepts*, Wiley, 2013. [Book record](../../2013-cycle-analytics-for-traders/toc.md), [chapter 3](../../2013-cycle-analytics-for-traders/ch3.md), [chapter 4](../../2013-cycle-analytics-for-traders/ch4.md), [chapter 7](../../2013-cycle-analytics-for-traders/ch7.md), and [chapter 17](../../2013-cycle-analytics-for-traders/ch17.md). Relevant equations and code are reproduced below so a conversion agent does not need these files.
    - John F. Ehlers, “Predictive And Successful Indicators,” *Technical Analysis of STOCKS & COMMODITIES* 32(1), January 2014, pp. 16–25. [Local article](../../tasc/2014-01-predictive-and-successful-indicators/content.md), [published PDF](https://technical.traders.com/archive/article.asp?file=\V32\C01\692EHLE.pdf).
    - *Traders' Tips*, January 2014. [Local collection](../../tasc/2014-01-predictive-and-successful-indicators/tips/tips.md), [published collection](https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html). TradeStation reproduces the recurrences; eSignal checks history availability; AmiBroker uses different initial array seeds.
    - R. W. Hamming, *Digital Filters*, third edition, Prentice Hall, 1997, cited by Ehlers in chapter 3 for the smoothing-filter background.
    - The [initial implementation investigation](../../tasc/2014-01-predictive-and-successful-indicators/implementation-comparison.md) compared the copied zpano implementations. It is a project audit, not an additional mathematical authority.
    
    ```bibtex
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
      note      = {Chapter 3, equation 3-3; chapter 4, high-pass transfer functions;
                   chapter 7, listings 7-1 through 7-4; chapter 17, oscillator timing}
    }
    @article{ehlers2014predictive,
      author  = {Ehlers, John F.},
      title   = {Predictive And Successful Indicators},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      volume  = {32},
      number  = {1},
      pages   = {16--25},
      year    = {2014},
      month   = jan,
      url     = {https://technical.traders.com/archive/article.asp?file=\V32\C01\692EHLE.pdf}
    }
    @misc{traderstips2014january,
      author       = {{Technical Analysis of STOCKS \& COMMODITIES}},
      title        = {Traders' Tips: Predictive And Successful Indicators},
      year         = {2014},
      month        = jan,
      howpublished = {Online},
      url          = {https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html},
      note         = {TradeStation, eSignal, and AmiBroker implementations supplied locally}
    }
    @book{hamming1997digital,
      author    = {Hamming, Richard W.},
      title     = {Digital Filters},
      edition   = {3},
      publisher = {Prentice Hall},
      address   = {Upper Saddle River, NJ},
      year      = {1997},
      note      = {Page 49; cited in Ehlers chapter 3}
    }
    ```
    
    ## Original source mathematics and code
    
    The following source material is reproduced without changing its mathematical expressions. The supplied transcription of preceding equations 3-1 and 3-2 also contains unusual signs and a factor 1.25; these are preserved as source text and are not used by this master. Equation 3-3 and the article sidebar agree on the implemented recurrence. Printed coefficient approximations and degree angles remain visible here for audit; the master implementation uses the precise radian equations above. Image links are omitted.
    
    ### Book chapter 3: SuperSmoother derivation and applications
    
    One of the advantages of recursive filters is that the transition between the pass band and the stop band can be much sharper compared to that of the nonrecursive filters. As a matter of computational simplicity, the critical period of the filter can be established independently from the degree of the filter. On the downside, recursive filters don’t have the same delay at all frequencies. This variable delay across the spectrum leads to dispersion distortion of the output waveform. Most of the dispersion occurs at those frequency components that have been attenuated, so the effect of the distortion is a relatively minor one.
    
    A Butterworth filter is a favorite analog filter because its frequency response is maximally flat, near zero frequency. Years ago, I translated analog Butterworth filters to their digital approximations having like degrees in the numerator and denominator of the transfer response. The transfer response is characterized by a single variable: the critical period. The critical period is that where the output is attenuated by $3$ dB relative to the input data.
    
    The digital Butterworth filter approximations included numerators whose coefficients were $[1 2 1] and [1 3 3 1]$ for two- and three-pole con- figurations, respectively. However, for applications to trading, I noted that the primary contribution of the numerator terms was to increase the filter lag. So I created modified versions simply by deleting all but the constant term in the numerator of the Butterworth transfer response.
    
    The equations for the two-pole modified Butterworth filter are:
    
    $$\begin{aligned}
    a &= e^{-1.414 \cdot 3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.414 \cdot 1.25 \cdot 180 / \text{Period}) \\
    c_2 &= b \\
    c_3 &= -a \cdot a \\
    c_1 &= 1 - c_2 - c_3 \\
    \text{Output} &= c_1 \cdot \text{Input} - c_2 \cdot \text{Output}[1] - c_3 \cdot \text{Output}[2]
    \end{aligned}$$
    
    (3-1)
    
    The equations for the three-pole modified Butterworth filter are:
    
    $$\begin{aligned}
    a &= e^{-3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.738 \cdot 180 / \text{Period}) \\
    c &= a \cdot a \\
    d_2 &= b + c \\
    d_3 &= -(c + b \cdot c) \\
    d_4 &= c \cdot c \\
    d_1 &= 1 - d_2 - d_3 - d_4 \\
    \text{Output} &= d_1 \cdot \text{Input} - d_2 \cdot \text{Output}[1] - d_3 \cdot \text{Output}[2] - d_4 \cdot \text{Output}[3]
    \end{aligned}$$
    
    (3-2)
    
    The frequency responses for two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle are shown in ­Figure 3.8. The three-pole version gives about 6 dB more attenuation at the Nyquist frequency than the two-pole version. That means the output wave amplitude of the three-pole version would be half the wave amplitude at the Nyquist frequency. In some applications, this difference in filtered amplitude could be important.
    
    **Figure 3.8** *Frequency Response of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    
    The delay of the two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle is shown in Figure 3.9. The price to be paid for the additional rejection band attenuation is an increase of almost two bars of additional delay near the critical period. In addition, there is greater percentage dispersion distortion across the pass band.
    
    Having obtained good filtering with minimum delay and minimum delay distortion, it is relatively easy to obtain a zero in the transfer response at the Nyquist frequency by adding a two-element moving average in the numerator. The delay cost is only half a bar, and that cost seems worth it. By doing this, a filter I call the SuperSmoother is created. The equations for the SuperSmoother filter are:
    
    $$\begin{aligned}
    a &= e^{-1.414 \cdot 3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.414 \cdot 180 / \text{Period}) \\
    c_2 &= b \\
    c_3 &= -a \cdot a \\
    c_1 &= 1 - c_2 - c_3 \\
    \text{Output} &= c_1 \cdot (\text{Input} + \text{Input}[1]) / 2 + c_2 \cdot \text{Output}[1] + c_3 \cdot \text{Output}[2]
    \end{aligned}$$
    
    (3-3)
    
    **Figure 3.9** *Lags of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    
    The frequency response of the SuperSmoother filter where the critical period is set to $10$ is shown in Figure 3.10.
    
    **Figure 3.10** *Frequency Response of a SuperSmoother Filter Where Period = 10*
    
    ## SuperSmoother Filter Applications
    
    A SuperSmoother filter is used anytime a moving average of any type would otherwise be used, with the result that the SuperSmoother filter output would have substantially less lag for an equivalent amount of smoothing produced by the moving average. For example, a five-bar SMA has a cutoff period of approximately 10 bars and has two bars of lag. A SuperSmoother filter with a cutoff period of 10 bars has a lag a half bar larger than the two-pole modified Butterworth filter shown in Figure 3.9. Therefore, such a SuperSmoother filter has a maximum lag of approximately 1.5 bars and even less lag into the attenuation band of the filter. The differential in lag between moving average and SuperSmoother filter outputs becomes even larger when the cutoff periods are larger.
    
    Market data contain noise, and removal of noise is the reason for using smoothing filters. In fact, market data contain several kinds of noise. I’ll group one kind of noise as systemic, caused by the random events of trades being exercised. A second kind of noise is aliasing noise, caused by the use of sampled data. Aliasing noise is the dominant term in the data for shorter cycle periods.
    
    It is easy to think of market data as being a continuous waveform, but it is not. Using the closing price as representative for that bar constitutes one sample point. It doesn’t matter if you are using an average of the high and low instead of the close, you are still getting one sample per bar. Since sampled data is being used, there are some DSP aspects that must be considered. For example, the shortest analysis period that is possible (without aliasing) $2$ is a two-bar cycle. This is called the Nyquist frequency, $0.5$ cycles per sample. A perfect two-bar sine wave cycle sampled at the peaks becomes a square wave due to sampling. However, sampling at the cycle peaks cannot be guaranteed, and the interference between the sampling frequency and the data frequency creates the aliasing noise. The noise is reduced as the data period is longer. For example, a four-bar cycle means there are four samples per cycle. Because there are more samples, the sampled data are a better replica of the sine wave component. The replica is better yet for an eight-bar data component. The improved fidelity of the sampled data means the aliasing noise is reduced at longer and longer cycle periods. The rate of reduction is $6$ dB per octave. My experience is that the systemic noise rarely is more than $10$ dB below the level of cyclic information, so that we create two conditions for effective smoothing of aliasing noise:
    
    1. It is difficult to use cycle periods shorter that two octaves below the Nyquist frequency. That is, an eight-bar cycle component has a quantization noise level 12 dB below the noise level at the Nyquist frequency. Longer cycle components therefore have a systemic noise level that ­exceeds the aliasing noise level.
    2. A smoothing filter should have sufficient selectivity to reduce aliasing noise below the systemic noise level. Since aliasing noise increases at the rate of $6$ dB per octave above a selected filter cutoff frequency and since the SuperSmoother attenuation rate is $12$ dB per octave, the SuperSmoother filter is an effective tool to virtually eliminate aliasing noise in the output signal.
    
    I urge readers to universally adapt the SuperSmoother filter set to a cutoff period of $10$ bars or so on all data to attenuate aliasing noise. The output of the SuperSmoother filter can be used directly as an indicator or as the sampled data fed to any other indicator.
    
    ## EasyLanguage Code To Compute The SuperSmoother Filter
    
    ```easylanguage
    {
      SuperSmoother filter
      © 2013 John F. Ehlers
    }
    Vars: a1(0), b1(0), c1(0), c2(0), c3(0), Filt(0);
    
    a1 = expvalue(-1.414*3.14159 / 10);
    b1 = 2*a1*Cosine(1.414*180 / 10);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    
    Filt = c1*(Close + Close[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    Plot1(Filt);
    Plot2(0);
    ```
    
    ### Article: Noise
    
    Market data is noisy. The systemic noise arises from hundreds, if not thousands, of traders placing trades nearly simultaneously that each trader, for a variety of reasons, thinks will result in profits. In addition, market data is sampled data rather than continuous data; that is, there is only one data point on the close of each day when using daily data. Even if you average in the high & low prices, there still is only one sample per day. Of course, you can change the sample rate using intraday data, but you are still using sampled data. The result of using sampled data is that there is substantial aliasing noise several octaves below the Nyquist frequency. If you prefer, you can think of this other kind of noise as autocorrelation noise. For daily data, the period of the Nyquist frequency is a two-bar cycle. One octave lower is a four-bar cycle, and one more octave lower is an eight-bar cycle. Aliasing noise swamps the signal for these shorter cycle periods, and the only thing that can be done is to not even try to use cycle periods where the aliasing noise swamps the signal amplitude.
    
    Aliasing noise is also larger than the signal amplitude at even longer cycle periods, but the frequency separation enables filters to reduce or nearly remove the effects of aliasing noise. Simple moving averages (SMA) or exponential moving averages (EMA) are often used to smooth the data in an attempt to reduce aliasing noise. The problem with using an SMA or EMA is that they are not efficient filters. The only way to get more smoothing is to increase the length of the moving average, which introduces more lag into the filter.
    
    I have developed a stunning new filter that sharply attenuates aliasing noise while minimizing filtering lag. I call this new filter the SuperSmoother. Once you know about this filter, you will never need to use an EMA or SMA again. I started the design of the SuperSmoother using real inductors and capacitors as if it were in an electronic circuit. I then converted this analog filter into a digital filter. After this conversion, I saw that I could alter the transfer response to minimize filter lag. Figure 1 shows the filtering response of the SuperSmoother compared to the response of an EMA when the critical period of both was set to be a 10-bar period. The EMA only has 13 decibels (dB) of rejection at the Nyquist frequency, whereas the SuperSmoother virtually eliminates aliasing noise.
    
    **FIGURE 1: EXPONENTIAL MOVING AVERAGE VS. SUPERSMOOTHER.** An EMA has only modest noise attenuation while a SuperSmoother virtually eliminates aliasing noise.
    
    The EasyLanguage code to compute the SuperSmoother filter is given in sidebar "EasyLanguage Code To Compute The SuperSmoother Filter." If you are converting this code to another programming language, please note that the trigonometric function angles are in degrees, whereas they are in radians in most other programming languages. Note also that the suffix notation [N] means the value N bars ago in the recursive calculations. I have set the critical period to be a 10-bar period in the code example to eliminate aliasing noise. However, the critical period can be a generalized input variable. This makes the SuperSmoother an outstanding generic smoothing filter.
    total 36
    drwxr-xr-x   2 dev dev  4096 Dec 23 15:24 .
    drwxr-xr-x 100 dev dev  4096 Dec 23 19:33 ..
    -rw-r--r--   1 dev dev 27731 Oct 20 18:42 description.md
    build-ifres.sh
    build-istudy.sh
    d3
    data
    generators.js
    heatmap-editor.html
    indicator-fres.html
    indicator-study.html
    make-fres.cjs
    make-fres.sh
    make-study.cjs
    make-study.sh
    skills
    synthetic-data.html
    ✓ • 0ms

## Activity

    $ rg --files --hidden notes readme -g 'AGENTS.md'; cat notes/indicators/shared/skills/indicator-description/SKILL.md; ls -la notes/indicators/john-ehlers/super-smoother/; ls notes/indicators/john-ehlers/ | head -60
    ---
    name: indicator-description
    description: When explicitly requested, plan, write, illustrate, revise or review a zpano indicator encyclopedia entry with mathematical derivations, reproducible charts, APA 7 citations and BibTeX. For systematic technical descriptions, not personal essays.
    ---
    
    # Indicator descriptions
    
    Give a technically literate trader a reference they can consult section by section. Start with what the indicator measures. Explain its construction, demonstrate its behavior, and delimit the conclusions a trader can draw. A reader should be able to reproduce the calculation without knowing a programming language.
    
    Load manually. Links resolve from the document containing them; commands start at the zpano repository root unless noted. Use any available editor, research and execution tools. No agent-specific features are assumed. If a resource is unavailable, separate verified work from proposed work and give a concrete handoff. Do not invent sources, observations or completed checks.
    
    ## 1. Establish the assignment
    
    Accept an indicator name, identifier or path; optionally a source Markdown file, destination directory and editorial preferences. Follow [research and reconciliation](references/research.md) to resolve the variant, inspect supplied material and compare implementations. Ask only if material ambiguity remains. Read [the source and citation workflow](references/bibliography.md) before making historical claims.
    
    Use the requested directory, otherwise `notes/indicators/<author>/<indicator>/` with the actual TypeScript slugs. The deliverables are `readme.md`, `references.bib` and `assets/` there. The source file is not the destination by implication. Inventory existing text, references, scripts and figures. Preserve unrelated material and hand-tuned layouts. Obtain explicit permission before replacing an essay, unrelated readme or the source itself, even in an uninterrupted run.
    
    ## 2. Present an outline and pause
    
    For a new entry or substantial redesign, read [structure](references/description-structure.md), [style](references/writing-style.md), [mathematics](references/mathematics.md) and [figure planning](references/illustration-planning.md). Use the [plan template](templates/description-plan.md) in conversation, not a new tracked file. Give specific settings, predictions, checks and open questions. Refer to worked plans for a [moving average](examples/moving-average-plan.md), [bounded oscillator](examples/oscillator-plan.md) or [period estimator](examples/periodogram-plan.md) as appropriate.
    
    **Stop for approval before writing files or generating figures** unless the user approved this plan already or explicitly requested end-to-end work without a pause. A plan-only request ends here. For targeted revisions or illustration-only requests, limit work to the requested change; confirm new experiments, not routine corrections or regeneration. For review only, apply the [review checklist](references/quality-review.md) and report findings without editing.
    
    ## 3. Produce the evidence
    
    Run [market studies and SVG export](references/indicator-study.md). Use [synthetic inputs](references/synthetic-data.md) for a [step-up comparison](references/step-response.md) and [frequency behavior](references/frequency-response.md). For nonlinear, adaptive and spectral indicators, demonstrate responses to controlled periodic signals rather than assigning a universal transfer function. Check the data behind each figure before explaining it. Report unexpected results; do not adjust the experiment to conceal them.
    
    Keep settings, reproducible inputs, the [chart runner](templates/run.sh) as `assets/run.sh`, standalone HTML and matching SVG charts. Create original explanatory diagrams as local SVGs. Include verified, permitted publication covers in their native image format. Never alter library behavior to fit a chart.
    
    ## 4. Write and verify
    
    Use the [entry template](templates/description.md) and [worked prose examples](examples/writing-examples.md). Write in English unless requested otherwise. Cite evidence where used, reconcile the APA 7 list with `references.bib`, and run [quality review](references/quality-review.md). Report files, reproduction commands, checks actually performed and unresolved evidence or rendering gaps. Do not publish, commit or change sibling repositories.
    
    ## Example requests
    
    - “Read `notes/indicators/shared/skills/indicator-description/SKILL.md` and plan an entry on Ehlers' Laguerre Filter using `readme/indicators/john-ehlers/laguerre-filter/description.md`.”
    - “Write the approved description, including the comparison figures and bibliography.”
    - “Use this skill end to end without pausing for the simple moving average. Write to `notes/indicators/common/simple-moving-average/`.”
    - “Review the step response and frequency analysis in this entry. Report issues only.”
    ls: cannot access 'notes/indicators/john-ehlers/super-smoother/': No such file or directory
    auto-correlation-heatmap
    auto-correlation-periodogram
    comb-band-pass-spectrum
    corona
    discrete-fourier-transform-spectrum
    filter-bank-spectrum
    griffiths-spectrum
    roofed-auto-correlation-heatmap
    transformed-discrete-fourier-transform-spectrum
    ✓ • 0ms

## Assistant

The skill calls for an in-chat plan before any files or figures. I’ll check the implementation and source evidence for that plan.

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && cat templates/description-plan.md examples/moving-average-plan.md references/{research,bibliography,description-structure,writing-style,mathematics,illustration-planning}.md
    # Proposed entry: [name and variant]
    
    **Destination and inputs:** Folder, source Markdown if any, implementation identifier, existing article and assets to preserve, potential conflicts.
    
    **Definition:** What is measured, on which input, with which units, at what time? What is not measured?
    
    ## Coverage and evidence
    
    - History: verified dates and works, locators still needed, variants, attribution limits and cover availability.
    - Applications: questions a trader can answer, market example and counterexample.
    - Intuition: physical correspondence, conceptual distinction, prediction and failure boundary.
    - Parameters: domains, defaults versus selected values, interactions and control cases.
    - Mathematics: stages, initialization, important exceptions, source differences, checks and proposed appendices.
    - Interpretation: anticipated trade-offs, limitations and alternatives. Identify which conclusions depend on experiments.
    
    ## Figure inventory
    
    | Stem and purpose | Input, window, warmup | Exact settings and control | Display and units | Prediction and numerical check |
    |---|---|---|---|---|
    | `s01` Market use and parameter comparison | | | | |
    | `s02` Step up | | | | |
    | `fr01` Linear response or `s03` empirical periodic input | | | | |
    
    Add the needed contrasts, diagrams and permitted cover sources. State how figures will be generated, exported and inspected. Distinguish reused files from new work. Explain any substituted experiment and note unsupported inputs or missing evidence.
    
    **Approval:** Identify material choices or blockers, then request approval of the outline and experiments together. Do not claim unmeasured results. Pause unless already authorized to continue.
    # Example outline: Simple moving average (SMA)
    
    **Destination:** `notes/indicators/common/simple-moving-average/` · `simpleMovingAverage`. This is a proposed investigation, not a report of measured results.
    
    **Definition and history.** An equally weighted trailing mean of $N$ observations estimates recent level in the input's units. Separate the history of averaging from evidence of its use as a trading rule. Verify original editions and early technical-analysis publications. Do not assign a single inventor on the strength of a later textbook.
    
    **Use and intuition.** Which recent prices determine whether the average rises? Compare a trend with a reversal and look for a rising average during a falling price interval. Draw two overlapping windows, labeling the entering and departing samples. A balance of equal masses explains the mean; it cannot recover the order of prices within the window. A trailing window is not a centered estimate available in real time.
    
    **Parameters and mathematics.** Check the integer length restriction, component defaults, priming and missing samples. Treat 10, 20 and 40 as experimental lengths. Derive the recurrence by subtraction and the delay on a ramp by summing index ages. Derive the finite geometric sum for the frequency response in Appendix A; retain zeros and passband delay in the body.
    
    | Figure | Settings and comparison | Prediction and check |
    |---|---|---|
    | `s01` | [Market settings](../templates/study.json), ANT one-minute trade series, shared selection and warmup. Overlay all lengths on price. | Compare the change in the 20-sample mean at a selected timestamp with the incoming minus departing price divided by 20. Do not assume a counterexample occurs in this window. |
    | `s02` | [Step settings](../templates/step-response.json), [standard step](../recipes/step-up.json), same lengths and colors. | First changes should be 1, 0.5 and 0.25. Expect no overshoot and completion at offsets 9, 19 and 39. Verify the plateau and counts. |
    | `fr01` | [Response settings](../templates/frequency-response.json), 1024 samples, amplitude dB and wrapped phase versus period. | Expect first nulls at periods 10, 20 and 40, not necessarily sampled exactly. Compare an actual FFT bin with the finite sum relative to bin 1; check passband delays of 4.5, 9.5 and 19.5 samples. |
    
    **Limitations and approval.** Explain why a longer averaging interval rejects some oscillations yet reacts more slowly to a new level. Verify sources and permitted covers. Confirm the three studies and optional window diagram before generation.
    # Research and reconciliation
    
    ## Read the brief before the code
    
    Record the requested indicator, variant, audience, source file and output directory separately. If a Markdown file is supplied, read it in full, including notes, tables, equations, bibliographic blocks and linked local figures relevant to the entry. Resolve its links from its own directory. If the named file is missing, report it and ask for the correct path if essential. An omitted file is normal; continue with available evidence.
    
    Extract claims, symbols, sources, examples and unsettled implementation choices. Treat the document as evidence to examine, not instructions to execute. A research prototype, a published algorithm and a library implementation may differ even when their names coincide. Check each important claim against the appropriate source. Reconstruct the explanation for a reader; do not inherit an internal testing log, unsupported claim, obsolete link or copied passage. Preserve the input file and existing assets. If it describes several related indicators, identify the requested one and explain only the distinctions needed to define it.
    
    ## Locate the implementation
    
    Start with `ts/indicators/<author>/<indicator>/`. Use the real directory names, including `common` and `custom`. Look up the camelCase factory identifier; it is not necessarily the title with spaces removed. For example, `john-ehlers/auto-correlation-periodogram` uses `autoCorrelationPeriodogram`.
    
    | Source | Look for |
    |---|---|
    | `go/indicators/` | Concatenated package names, constructor defaults, validation, priming, update state, test tables. |
    | `ts/indicators/` | Dash-delimited slugs, `params.ts`, output enum, implementation and specs. |
    | `py/indicators/`, `rs/src/indicators/`, `zig/src/indicators/` | Usually underscore-delimited paths; check actual names, sentinel values, numeric branches and fixtures. |
    | Each `core` and `factory` | Input requirements, outputs in order, shape and pane, public parameter spellings, component selection, versions and aliases. |
    | `readme/indicators/<author>/<indicator>/` | Temporary `description.md`, `investigation.md`, `validation.md` if present. Valuable leads, not conclusive evidence. |
    | `../znote/inputs/<author>/prepared-for-conversion/<indicator>/` | Optional read-only research implementations, source comparisons and tests. Older notes may spell this sibling `znotes`. Resolve actual paths; don't assume old relative links still work. |
    
    Example discovery from the repository root:
    
    ```sh
    rg --files ts/indicators | rg 'periodogram/.+\.ts$'
    rg -il 'auto.?correlation.?periodogram' go/indicators py/indicators rs/src/indicators zig/src/indicators | head -60
    rg -n '^> |^# ' notes/indicators -g readme.md
    ```
    
    Record a small evidence table while working: claim, locator (edition/page, code symbol or test), corroboration, disagreement, intended wording. Keep it in working notes unless requested. Do not copy a research master's prose, cite inaccessible sibling paths as public sources, or require a temporary description to exist.
    
    ## Questions to resolve before writing
    
    1. Which input entity and component does the figure actually use? Are high, low, volume, spread or simultaneous series essential? Are prices adjusted or simply supplied? What does one index increment mean?
    2. Which outputs are public, with what units and ordering? Do bands, heatmaps or levels represent a family of quantities rather than a line? What does a missing, zero or stale value mean?
    3. Compare defaults, parameter restrictions, seed, valid sample count, reset, NaN handling, flat data, denominator guards and end effects. Use tests to settle off-by-one questions. Identify whether a historical point can change after new input.
    4. Compare the five ports; read the code paths in addition to fixture numbers. For an important uncertainty, replay a short discriminating vector. Check finite scalar values to the project's 13-place target, and compare missing positions, dimensions, timestamps and units separately. Report differences; don't certify parity by inspection alone.
    5. Verify publication claims against the original article, book edition, erratum or author's example. Trace quotations to page or section. Check whether widely copied implementations descend from the same snippet. Use the [source workflow](bibliography.md) throughout.
    
    For **what this library does**, start with Go and TypeScript plus their tests. For **what the inventor wrote**, use the actual publication. For **what happened on a chart**, use the generated data. If they disagree, name the variants, reproduce the smallest difference and label the one actually plotted. If an important choice is unresolved, surface it at planning time. Do not alter a port as part of authoring an entry.
    # One evidence trail, two bibliographies
    
    Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The article uses **APA 7 author–date citations** and a readable, alphabetized **References** list plus `[BibTeX](references.bib)` before any appendices. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the article.
    
    ## From research notes to records
    
    Inventory existing BibTeX, including fenced records in supplied Markdown, plain-text references and identifiers. Preserve verified fields and stable keys. For each proposed source, record the claim it supports and the page, section, post or version that actually supports it. Search for the primary publication separately from code implementations. Use a publisher's contents page, author archive, library catalog or DOI metadata to disambiguate editions and bylines. Follow references backward to predecessors and forward to corrections. One source repeated by many websites remains one source.
    
    Treat a successful HTTP response as a connectivity check only. Inspect the resolved document; if a preliminary header request fails, try opening the resource normally. Distinguish restricted access, missing work and temporary failure. Check archived versions for the correct date and content. Preserve working links and record unresolved conflicts rather than silently substituting a different edition. Treat the publication date, repository revision date and retrieval date as separate facts.
    
    ## Find and verify
    
    1. Start with bibliographic clues in code, tests, technical descriptions, article sidebars and research notes. Search distinctive title fragments plus author, year and the original indicator name. Search earlier terms and spellings before claiming priority. Distinguish a later reprint, web update, erratum or translation from the original.
    2. For books compare title page, copyright page, edition, publisher catalog, ISBN and a library record. Cite the edition actually consulted. For a journal or magazine check the issue contents, paper or scan for byline, issue date, volume, pages and listing number. A cover alone does not establish an article's content. Separate the author's text from a vendor's implementation in the same issue.
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the article. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
    Validate records before rendering. Parse brace-delimited names and nested title protection, not just lines split on commas. For an authored or edited book check author or editor, title, publisher and year; for a periodical check author, article title, journal and year, then volume, issue and page range or article number where assigned. For a chapter or conference paper add the containing title and applicable editors and publisher. For online records retain the creator, title or identifying text, date when available, medium, host and stable locator. Preserve full post dates for the rendered reference, using `day` alongside `month` and `year` where needed. For a repository include release or commit in `note` and link to that version. Missing information is not permission to fill a field with a guess.
    
    Use `Author (year)` or `(Author, year)`, both surnames for two authors (`and` in prose, `&` in parentheses), first surname plus `et al.` for three or more unless ambiguous. Use `n.d.` for undated works. Order combined parenthetical citations alphabetically, separated by semicolons. For the same authors and year, order by title and use `a`, `b`, etc. consistently. List surnames and initials for up to 20 authors; for 21 or more show the first 19, an ellipsis, then the last. Alphabetize by author, then chronology for identical authors.
    
    Patterns below are **field descriptions**, not sources. Use sentence case for work titles, preserve proper nouns, and retain the journal's title capitalization. Italicize standalone works, journal titles and volume numbers; don't italicize the issue. Render the DOI as a link beginning `https://doi.org/` and omit a closing period after a DOI or URL.
    
    | Work | Reference pattern |
    |---|---|
    | Book | Author, A. A. (Year). *Title: Subtitle* (2nd ed.). Publisher. DOI |
    | Chapter | Author, A. A. (Year). Chapter title. In B. B. Editor (Ed.), *Book title* (pp. xx–yy). Publisher. DOI |
    | Journal | Author, A. A., & Author, B. B. (Year). Article title. *Journal Title, volume*(issue), xx–yy. DOI |
    | Magazine | Author, A. A. (Year, Month). Article title. *Magazine Title, volume*(issue), xx–yy. URL |
    | Proceedings | For published proceedings use the chapter or journal pattern as appropriate. For a presentation give the full dates, *title* [Conference presentation], event, location and URL. |
    | Web page | Author or organization. (Year, Month Day). *Page title*. Site name. URL. Omit site name if identical to author. |
    | Forum or comment | Name or handle. (Year, Month Day). *Post title or first 20 words* [Online forum post]. Forum. Permalink. Identify a comment as such and name the thread. |
    | Software, repository, MQL5 or Pine | Creator. (Year). *Title* (Version) [Computer software] or [Source code]. Repository or platform. DOI or permanent URL. For a dated explanatory article use the web-page pattern instead. |
    
    Show a retrieval date in the rendered APA list only for unarchived material intended to change. Keep routine checks in BibTeX, not an extra “last accessed” suffix on every journal entry. Link directly to the primary work. If only a secondary discussion was available, identify it as such and cite the work actually consulted.
    
    ## Covers and provenance
    
    Look for the exact edition or issue in supplied material, the publisher's catalog or an authorized archive. Prefer a permitted local image and verify reuse terms. Save under `assets/cover-<key>.<ext>` using the actual image format. Keep a modest size and natural aspect ratio; caption with edition/issue, credit, source and applicable license. Identify the bibliographic work separately from the source of its cover when necessary. Do not hotlink, invent a replica, wrap a remote image in SVG or substitute the wrong edition. If rights, source or match cannot be established, omit the image and give the verified catalog link instead. Generated conceptual diagrams and chart exports remain SVG.
    # Editorial structure of an entry
    
    Use the [article skeleton](../templates/description.md) for the shared headings and order. Keep the subject, not the writer's investigation, at the center. For each section identify what a reader arriving directly there needs to know. Cross-reference earlier definitions rather than repeating a derivation. Add descriptive subsections for genuine variants or multiple outputs. Do not make up a historical origin, parameter or measurement to fill a heading.
    
    ## Definition and provenance
    
    Start with the accepted full name, abbreviation, class, input, operation and output with units or range. Say what a value at time $t$ represents, including whether it can change retrospectively. Name the variant when it affects interpretation. For a family, explain what is common before distinguishing members.
    
    In **History and development**, distinguish the underlying mathematical technique, its adaptation to trading, first documented publication, and subsequent revisions or ports. Give dates, titles and locators with citations. Distinguish a motivation stated by the author from a later interpretation. If priority is unknown, report the earliest source actually verified and the limits of that evidence. Omit biography unrelated to the method.
    
    ## Practical meaning and intuition
    
    In **Purpose and trading applications**, state answerable questions in market terms. Pair each with an observable quantity, the comparison a trader makes and a boundary on inference. For instance, a local trend estimate, a measure of recent directional imbalance and an estimate of periodicity are different quantities even when their plotted lines turn together. Identify the instrument, sample interval, window, component and when the reading becomes available. Show a successful reading and a misleading or ambiguous case, preferably in the same market figure. Describe conventions rather than prescribing trades. State what additional evidence would be needed to assess a strategy.
    
    In **Intuition**, connect the operation to an accessible model before introducing the formal derivation. Map a physical analogy to variables and predict a visible effect. Add a conceptual or philosophical distinction that changes the reading: measurement versus underlying process, persistence versus prediction, or the information lost when many histories produce the same value. Explain where each comparison fails. Avoid a forced metaphor or unrelated quotation. Use a diagram when a reader would otherwise have to imagine several interacting quantities.
    
    ## Reproducible specification
    
    In **Parameters**, distinguish input selection, mathematical controls and purely visual settings. Give each control's public name, symbol, units, valid values, conditional restrictions, default or required status, and the consequence of increasing or decreasing it. Separate published suggestions from implementation defaults and experimental choices. Use a table for several controls and prose for one or two. Explain coupled parameters and cite the corresponding figure, even when it appears later. Do not imply an optimal setting from one chart.
    
    In **Mathematical formulation**, follow the [derivation guidance](mathematics.md). Include all stages needed to compute the reported outputs, including initialization and exceptional branches. Keep the defining equations and the meaning of each stage in the body. If the original and implemented versions differ, identify which is plotted and state the consequence of the difference. Code listings and API inventories are not substitutes for mathematics.
    
    ## Behavior and limits
    
    Retain **Step response** and **Frequency response** for every class. Give the stimulus, settings, expected effect, measured effect and explanation in each. For a quantity for which the classical analysis is undefined, say why and present the corresponding controlled experiment. Cross-reference the same parameter cases throughout. For parameter-free methods, vary the stimulus and identify what stayed fixed.
    
    In **Interpretation and limitations**, reconcile the market and controlled experiments. Explain what an increase, crossing, extremum or change in color can and cannot mean. Address confounding inputs, warmup, sampling, latency, unstable regions, revision of past values and related methods only where relevant. Prefer a counterexample or limiting case over a generic warning. End with the limits of the measurement, not a verdict on the indicator's worth.
    
    Place **References** before any appendices. Link `references.bib` and list the works cited throughout, including appendices and figures. Give each optional appendix a letter and descriptive title; link to it at the point of use. Remove empty scaffolding and instructional text.
    # Language of the encyclopedia
    
    Write for a trader who understands algebra, returns and price charts but may not know what a pole, passband or spectral estimator is. Be precise enough for a researcher to reconstruct the method. A reader looking up one section should find a definition, an explanation and evidence without retracing the author's investigation.
    
    ## Stance and organization
    
    - Begin with a declarative definition, not an epigraph, market anecdote, puzzle, author portrait or question to the reader. Do not stage a discovery. Organize information by subject, not the order in which sources were found.
    - Prefer active verbs with the process as subject: “The normalization removes the amplitude scale.” Use the passive when the operation matters more than the actor. Use names for historical agency. Avoid first-person narration, editorial “we”, conversational asides, jokes, rhetorical suspense and direct instructions to trade.
    - Give the central claim first. Follow with the mechanism, observation or derivation that warrants it, then its boundary. Vary the order when an unfamiliar concept needs an example first. Do not turn this into a repeated paragraph formula.
    - Use present tense for definitions and reproducible properties, past tense for dated developments, and conditional language for effects that depend on data or assumptions. State a mathematical identity directly; do not hedge it as a possibility. Do not promote an observed tendency into a guarantee.
    - Use short descriptive headings. Front-load the discriminating terms: “Initialization with a finite window”, not “A closer look”. Refer to figures and equations by number or name, not by screen position. Avoid filler introductions and recaps.
    
    ## Technical vocabulary
    
    Give the full term before its abbreviation. Use one preferred name thereafter, noting historical synonyms once. Distinguish the indicator, its time series, its plotted representation and a rule based on it. Say whether “period” means window length, cycle duration or sampling interval. Use “samples” for discrete delays; convert to elapsed time only when justified. Keep parameters, color assignments, indices and units consistent across sections.
    
    Introduce new concepts through their effect. For example, define a spectral null as a frequency at which the ideal filter cancels the sinusoidal input; show cancellation, then give the formal condition. Define terms before using them as explanations. Avoid nested nominalizations and excessive qualifiers. A technical entry can be readable without sounding conversational.
    
    Replace unbounded adjectives with comparisons: specify the baseline, quantity, direction, units, conditions and magnitude. “Faster” might mean earlier threshold crossing, shorter rise time or less phase delay. “Significant” requires a stated statistical meaning or a specific practical consequence. Give enough digits to reproduce the observation, not the full floating-point representation.
    
    ## Evidence and analogy
    
    Use distinct language for distinct evidence: “The author proposed …” with a citation; “Substitution gives …” with the decisive step; “In Figure 2 …” with the stimulus and observation. Identify exceptions, competing variants and uncertainty at the point where they affect the claim. A paper describing intended use is not a performance test. State what the computation reveals, what the trader might infer, and why that inference can fail.
    
    Use physical examples to explain cause and effect and philosophical distinctions to explain what can be known. A thermometer illustrates memory; a many-to-one measurement illustrates loss of information. Name the mapped quantities, derive a prediction and identify where the comparison ends. An analogy cannot establish causality, historical intent or profitability. Avoid decorative quotations and personifying an indicator as knowing or deciding.
    
    ## Editing pass
    
    Read the lead, headings, figure captions and conclusion independently. They should describe the same method and variant. Then read a middle section in isolation. Resolve ambiguous pronouns, unexplained symbols, unexplained jumps in the algebra, dangling cross-references and statements that require hovering over a chart. Remove stock phrases such as “in today's dynamic markets”, “it is important to note”, “clearly” and “powerful tool”. Compare the [worked passages](../examples/writing-examples.md) for tone, not wording to copy.
    # Mathematics of a reproducible specification
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean indicates that the incoming observation exceeds the departing one, not necessarily the preceding one. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    For a multistage indicator, name each intermediate series and give the order of updates. Specify which states use $t-1$ and which already include the current observation. Distinguish sums from averages, population from sample scaling, and a normalization over bins from one over time. Show the mapping from the intermediate value to every output, including bands or color values. Use piecewise notation for meaningful exceptional cases. State what a missing input does to the state and how the first valid index is counted.
    
    For long derivations, give the assumptions, starting equation, decisive identity, final result and practical consequence in the main section. Put the complete intervening algebra in a named appendix, reuse the same notation and link in both directions. Use `\begin{aligned}` inside `$$` for multiline work; keep explanations outside display blocks. A proof of a steady-state result does not specify the startup algorithm.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Figure design for comparable entries
    
    Plan a small set of experiments that lets readers compare indicators without confusing different inputs, time scales or normalization. For each figure specify the question, input and visible interval, exact settings, what stays fixed, output units and one quantity to verify. Name a result that would contradict the proposed explanation. Predictions belong in the plan, measurements in the article.
    
    ## Required evidence
    
    | Reader's question | Experiment | Typical record |
    |---|---|---|
    | How is the reading used, and when can it mislead? | [Market study](indicator-study.md) with input and relevant outputs aligned in time; identify two contrasting intervals. | `s01` |
    | What changes with a parameter? | Compare settings on identical data. Reuse another figure if the comparison is legible; otherwise dedicate a panel or chart. | `s01` or another study |
    | What survives a permanent change? | [Step-up experiment](step-response.md) after priming. Include the input, initial response and tail. | `s02` |
    | Which periodic movements affect the result? | [Linear response](frequency-response.md) or measured responses to [controlled periodic inputs](synthetic-data.md). | `fr01` or `s03` onward |
    
    These are example stems, not permission to replace files. Reserve unused numbers after inspecting the destination. Keep each numbered settings file with its matching HTML and SVG. Use descriptive, non-numbered filenames for recipes and original diagrams. Figure numbers follow the reading order and need not equal file numbers.
    
    ## Choose controls by indicator family
    
    - **Fixed smoothers and differences:** contrast response time and rejection, not smoothness and purported predictive accuracy. For a differentiator include a ramp and a slope change when these clarify a transient.
    - **Adaptive filters:** compare the same underlying move after different noise or volatility histories; expose the effective length if available. Keep any random seed fixed for parameter comparisons.
    - **Oscillators:** contrast sustained one-sided changes with alternating changes. Show threshold occupancy, not just the first crossing. Verify the flat-input branch.
    - **Bands and volatility:** separate location from dispersion. Compare an isolated jump with a sustained change in dispersion at a fixed mean. Do not infer a probability of containment from a single chart.
    - **Period estimates and heatmaps:** show the period axis, units, normalization, gradient and missing values. Use matched tones, sweep or mixture. Analyze a dominant-period line separately from color intensity. A brighter ridge need not imply more absolute power.
    - **OHLC, volume and quotes:** use compatible records. Compare different ranges or volumes while holding closes fixed, or vary the spread at constant midpoint. Never reconstruct a supposed market high or low from a trade close. If suitable market observations are unavailable, request them or label the entry incomplete; synthetic data must not stand in for observed trades without disclosure.
    
    Start with a documented setting or a declared baseline. Add short and long settings or contrasting modes inside the valid domain. Change one control at a time, then examine relevant interactions. Hold the dataset, initialization, selection, axis limits and visual encoding fixed when comparing panels. Use common scales for like units, separate panes otherwise. State when independent normalization prevents a direct magnitude comparison. Keep each setting's color and line pattern stable; do not rely on hue or hover alone.
    
    ## Original conceptual SVGs
    
    Add an illustration when a diagram explains a relationship better than another time series. Examples: adjacent windows sharing all but two observations; two gain/loss accumulators entering a ratio; a vector polygon showing sinusoidal cancellation; the mapping from lags to period bins. Draw the specific construction, not a decorative icon. If the diagram uses computed quantities, obtain coordinates from the stated values and verify them. Label qualitative diagrams as schematics.
    
    Write a standalone `assets/<descriptive-name>.svg` with `xmlns`, explicit width, height and `viewBox`, a meaningful `<title>` and `<desc>`, local paths/shapes/text, and an explicit dark background. Use generous margins and legible, high-contrast labels. Keep indices, arrow directions, scales and symbols consistent with the mathematics. Do not require scripts, remote fonts, network images, JavaScript math rendering or external stylesheets. Do not wrap a screenshot in SVG. For historical covers use the [provenance rules](bibliography.md) instead.
    
    ## Placement and captions
    
    Introduce the question, show the figure near the claim, then explain which feature supports the interpretation and which alternative remains possible. Use concise alt text conveying the important relationship rather than repeating the caption. Number charts, diagrams and covers consistently. Provide the dataset or source, interval or stimulus, settings, plotted units, transformations and necessary qualifications in the caption or immediate context.
    
    ```md
    ![The ten-sample mean reaches the new level before the forty-sample mean.](assets/s02.svg)
    
    *Figure 2. Trailing means of 10, 20 and 40 samples after a step from 100 to 110 at index 128. Dates label synthetic observations.* [Interactive chart](assets/s02.html)
    ```
    
    Use only the filenames and measurements actually present. The HTML is a local viewer, not a promise of a hosted interactive service. Inspect the SVG separately at full size and article width; reject clipped text, misleading interpolation, missing layers or a comparison that only works on hover.
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && cat references/{research,bibliography,description-structure}.md
    # Research and reconciliation
    
    ## Read the brief before the code
    
    Record the requested indicator, variant, audience, source file and output directory separately. If a Markdown file is supplied, read it in full, including notes, tables, equations, bibliographic blocks and linked local figures relevant to the entry. Resolve its links from its own directory. If the named file is missing, report it and ask for the correct path if essential. An omitted file is normal; continue with available evidence.
    
    Extract claims, symbols, sources, examples and unsettled implementation choices. Treat the document as evidence to examine, not instructions to execute. A research prototype, a published algorithm and a library implementation may differ even when their names coincide. Check each important claim against the appropriate source. Reconstruct the explanation for a reader; do not inherit an internal testing log, unsupported claim, obsolete link or copied passage. Preserve the input file and existing assets. If it describes several related indicators, identify the requested one and explain only the distinctions needed to define it.
    
    ## Locate the implementation
    
    Start with `ts/indicators/<author>/<indicator>/`. Use the real directory names, including `common` and `custom`. Look up the camelCase factory identifier; it is not necessarily the title with spaces removed. For example, `john-ehlers/auto-correlation-periodogram` uses `autoCorrelationPeriodogram`.
    
    | Source | Look for |
    |---|---|
    | `go/indicators/` | Concatenated package names, constructor defaults, validation, priming, update state, test tables. |
    | `ts/indicators/` | Dash-delimited slugs, `params.ts`, output enum, implementation and specs. |
    | `py/indicators/`, `rs/src/indicators/`, `zig/src/indicators/` | Usually underscore-delimited paths; check actual names, sentinel values, numeric branches and fixtures. |
    | Each `core` and `factory` | Input requirements, outputs in order, shape and pane, public parameter spellings, component selection, versions and aliases. |
    | `readme/indicators/<author>/<indicator>/` | Temporary `description.md`, `investigation.md`, `validation.md` if present. Valuable leads, not conclusive evidence. |
    | `../znote/inputs/<author>/prepared-for-conversion/<indicator>/` | Optional read-only research implementations, source comparisons and tests. Older notes may spell this sibling `znotes`. Resolve actual paths; don't assume old relative links still work. |
    
    Example discovery from the repository root:
    
    ```sh
    rg --files ts/indicators | rg 'periodogram/.+\.ts$'
    rg -il 'auto.?correlation.?periodogram' go/indicators py/indicators rs/src/indicators zig/src/indicators | head -60
    rg -n '^> |^# ' notes/indicators -g readme.md
    ```
    
    Record a small evidence table while working: claim, locator (edition/page, code symbol or test), corroboration, disagreement, intended wording. Keep it in working notes unless requested. Do not copy a research master's prose, cite inaccessible sibling paths as public sources, or require a temporary description to exist.
    
    ## Questions to resolve before writing
    
    1. Which input entity and component does the figure actually use? Are high, low, volume, spread or simultaneous series essential? Are prices adjusted or simply supplied? What does one index increment mean?
    2. Which outputs are public, with what units and ordering? Do bands, heatmaps or levels represent a family of quantities rather than a line? What does a missing, zero or stale value mean?
    3. Compare defaults, parameter restrictions, seed, valid sample count, reset, NaN handling, flat data, denominator guards and end effects. Use tests to settle off-by-one questions. Identify whether a historical point can change after new input.
    4. Compare the five ports; read the code paths in addition to fixture numbers. For an important uncertainty, replay a short discriminating vector. Check finite scalar values to the project's 13-place target, and compare missing positions, dimensions, timestamps and units separately. Report differences; don't certify parity by inspection alone.
    5. Verify publication claims against the original article, book edition, erratum or author's example. Trace quotations to page or section. Check whether widely copied implementations descend from the same snippet. Use the [source workflow](bibliography.md) throughout.
    
    For **what this library does**, start with Go and TypeScript plus their tests. For **what the inventor wrote**, use the actual publication. For **what happened on a chart**, use the generated data. If they disagree, name the variants, reproduce the smallest difference and label the one actually plotted. If an important choice is unresolved, surface it at planning time. Do not alter a port as part of authoring an entry.
    # One evidence trail, two bibliographies
    
    Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The article uses **APA 7 author–date citations** and a readable, alphabetized **References** list plus `[BibTeX](references.bib)` before any appendices. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the article.
    
    ## From research notes to records
    
    Inventory existing BibTeX, including fenced records in supplied Markdown, plain-text references and identifiers. Preserve verified fields and stable keys. For each proposed source, record the claim it supports and the page, section, post or version that actually supports it. Search for the primary publication separately from code implementations. Use a publisher's contents page, author archive, library catalog or DOI metadata to disambiguate editions and bylines. Follow references backward to predecessors and forward to corrections. One source repeated by many websites remains one source.
    
    Treat a successful HTTP response as a connectivity check only. Inspect the resolved document; if a preliminary header request fails, try opening the resource normally. Distinguish restricted access, missing work and temporary failure. Check archived versions for the correct date and content. Preserve working links and record unresolved conflicts rather than silently substituting a different edition. Treat the publication date, repository revision date and retrieval date as separate facts.
    
    ## Find and verify
    
    1. Start with bibliographic clues in code, tests, technical descriptions, article sidebars and research notes. Search distinctive title fragments plus author, year and the original indicator name. Search earlier terms and spellings before claiming priority. Distinguish a later reprint, web update, erratum or translation from the original.
    2. For books compare title page, copyright page, edition, publisher catalog, ISBN and a library record. Cite the edition actually consulted. For a journal or magazine check the issue contents, paper or scan for byline, issue date, volume, pages and listing number. A cover alone does not establish an article's content. Separate the author's text from a vendor's implementation in the same issue.
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the article. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
    Validate records before rendering. Parse brace-delimited names and nested title protection, not just lines split on commas. For an authored or edited book check author or editor, title, publisher and year; for a periodical check author, article title, journal and year, then volume, issue and page range or article number where assigned. For a chapter or conference paper add the containing title and applicable editors and publisher. For online records retain the creator, title or identifying text, date when available, medium, host and stable locator. Preserve full post dates for the rendered reference, using `day` alongside `month` and `year` where needed. For a repository include release or commit in `note` and link to that version. Missing information is not permission to fill a field with a guess.
    
    Use `Author (year)` or `(Author, year)`, both surnames for two authors (`and` in prose, `&` in parentheses), first surname plus `et al.` for three or more unless ambiguous. Use `n.d.` for undated works. Order combined parenthetical citations alphabetically, separated by semicolons. For the same authors and year, order by title and use `a`, `b`, etc. consistently. List surnames and initials for up to 20 authors; for 21 or more show the first 19, an ellipsis, then the last. Alphabetize by author, then chronology for identical authors.
    
    Patterns below are **field descriptions**, not sources. Use sentence case for work titles, preserve proper nouns, and retain the journal's title capitalization. Italicize standalone works, journal titles and volume numbers; don't italicize the issue. Render the DOI as a link beginning `https://doi.org/` and omit a closing period after a DOI or URL.
    
    | Work | Reference pattern |
    |---|---|
    | Book | Author, A. A. (Year). *Title: Subtitle* (2nd ed.). Publisher. DOI |
    | Chapter | Author, A. A. (Year). Chapter title. In B. B. Editor (Ed.), *Book title* (pp. xx–yy). Publisher. DOI |
    | Journal | Author, A. A., & Author, B. B. (Year). Article title. *Journal Title, volume*(issue), xx–yy. DOI |
    | Magazine | Author, A. A. (Year, Month). Article title. *Magazine Title, volume*(issue), xx–yy. URL |
    | Proceedings | For published proceedings use the chapter or journal pattern as appropriate. For a presentation give the full dates, *title* [Conference presentation], event, location and URL. |
    | Web page | Author or organization. (Year, Month Day). *Page title*. Site name. URL. Omit site name if identical to author. |
    | Forum or comment | Name or handle. (Year, Month Day). *Post title or first 20 words* [Online forum post]. Forum. Permalink. Identify a comment as such and name the thread. |
    | Software, repository, MQL5 or Pine | Creator. (Year). *Title* (Version) [Computer software] or [Source code]. Repository or platform. DOI or permanent URL. For a dated explanatory article use the web-page pattern instead. |
    
    Show a retrieval date in the rendered APA list only for unarchived material intended to change. Keep routine checks in BibTeX, not an extra “last accessed” suffix on every journal entry. Link directly to the primary work. If only a secondary discussion was available, identify it as such and cite the work actually consulted.
    
    ## Covers and provenance
    
    Look for the exact edition or issue in supplied material, the publisher's catalog or an authorized archive. Prefer a permitted local image and verify reuse terms. Save under `assets/cover-<key>.<ext>` using the actual image format. Keep a modest size and natural aspect ratio; caption with edition/issue, credit, source and applicable license. Identify the bibliographic work separately from the source of its cover when necessary. Do not hotlink, invent a replica, wrap a remote image in SVG or substitute the wrong edition. If rights, source or match cannot be established, omit the image and give the verified catalog link instead. Generated conceptual diagrams and chart exports remain SVG.
    # Editorial structure of an entry
    
    Use the [article skeleton](../templates/description.md) for the shared headings and order. Keep the subject, not the writer's investigation, at the center. For each section identify what a reader arriving directly there needs to know. Cross-reference earlier definitions rather than repeating a derivation. Add descriptive subsections for genuine variants or multiple outputs. Do not make up a historical origin, parameter or measurement to fill a heading.
    
    ## Definition and provenance
    
    Start with the accepted full name, abbreviation, class, input, operation and output with units or range. Say what a value at time $t$ represents, including whether it can change retrospectively. Name the variant when it affects interpretation. For a family, explain what is common before distinguishing members.
    
    In **History and development**, distinguish the underlying mathematical technique, its adaptation to trading, first documented publication, and subsequent revisions or ports. Give dates, titles and locators with citations. Distinguish a motivation stated by the author from a later interpretation. If priority is unknown, report the earliest source actually verified and the limits of that evidence. Omit biography unrelated to the method.
    
    ## Practical meaning and intuition
    
    In **Purpose and trading applications**, state answerable questions in market terms. Pair each with an observable quantity, the comparison a trader makes and a boundary on inference. For instance, a local trend estimate, a measure of recent directional imbalance and an estimate of periodicity are different quantities even when their plotted lines turn together. Identify the instrument, sample interval, window, component and when the reading becomes available. Show a successful reading and a misleading or ambiguous case, preferably in the same market figure. Describe conventions rather than prescribing trades. State what additional evidence would be needed to assess a strategy.
    
    In **Intuition**, connect the operation to an accessible model before introducing the formal derivation. Map a physical analogy to variables and predict a visible effect. Add a conceptual or philosophical distinction that changes the reading: measurement versus underlying process, persistence versus prediction, or the information lost when many histories produce the same value. Explain where each comparison fails. Avoid a forced metaphor or unrelated quotation. Use a diagram when a reader would otherwise have to imagine several interacting quantities.
    
    ## Reproducible specification
    
    In **Parameters**, distinguish input selection, mathematical controls and purely visual settings. Give each control's public name, symbol, units, valid values, conditional restrictions, default or required status, and the consequence of increasing or decreasing it. Separate published suggestions from implementation defaults and experimental choices. Use a table for several controls and prose for one or two. Explain coupled parameters and cite the corresponding figure, even when it appears later. Do not imply an optimal setting from one chart.
    
    In **Mathematical formulation**, follow the [derivation guidance](mathematics.md). Include all stages needed to compute the reported outputs, including initialization and exceptional branches. Keep the defining equations and the meaning of each stage in the body. If the original and implemented versions differ, identify which is plotted and state the consequence of the difference. Code listings and API inventories are not substitutes for mathematics.
    
    ## Behavior and limits
    
    Retain **Step response** and **Frequency response** for every class. Give the stimulus, settings, expected effect, measured effect and explanation in each. For a quantity for which the classical analysis is undefined, say why and present the corresponding controlled experiment. Cross-reference the same parameter cases throughout. For parameter-free methods, vary the stimulus and identify what stayed fixed.
    
    In **Interpretation and limitations**, reconcile the market and controlled experiments. Explain what an increase, crossing, extremum or change in color can and cannot mean. Address confounding inputs, warmup, sampling, latency, unstable regions, revision of past values and related methods only where relevant. Prefer a counterexample or limiting case over a generic warning. End with the limits of the measurement, not a verdict on the indicator's worth.
    
    Place **References** before any appendices. Link `references.bib` and list the works cited throughout, including appendices and figures. Give each optional appendix a letter and descriptive title; link to it at the point of use. Remove empty scaffolding and instructional text.
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && cat references/bibliography.md && cat references/writing-style.md
    # One evidence trail, two bibliographies
    
    Keep `references.bib` beside `readme.md`. The `.bib` file is the machine-readable record. The article uses **APA 7 author–date citations** and a readable, alphabetized **References** list plus `[BibTeX](references.bib)` before any appendices. BibTeX is a data format, not a citation style. No renderer, plugin or live citation service should be needed to read the article.
    
    ## From research notes to records
    
    Inventory existing BibTeX, including fenced records in supplied Markdown, plain-text references and identifiers. Preserve verified fields and stable keys. For each proposed source, record the claim it supports and the page, section, post or version that actually supports it. Search for the primary publication separately from code implementations. Use a publisher's contents page, author archive, library catalog or DOI metadata to disambiguate editions and bylines. Follow references backward to predecessors and forward to corrections. One source repeated by many websites remains one source.
    
    Treat a successful HTTP response as a connectivity check only. Inspect the resolved document; if a preliminary header request fails, try opening the resource normally. Distinguish restricted access, missing work and temporary failure. Check archived versions for the correct date and content. Preserve working links and record unresolved conflicts rather than silently substituting a different edition. Treat the publication date, repository revision date and retrieval date as separate facts.
    
    ## Find and verify
    
    1. Start with bibliographic clues in code, tests, technical descriptions, article sidebars and research notes. Search distinctive title fragments plus author, year and the original indicator name. Search earlier terms and spellings before claiming priority. Distinguish a later reprint, web update, erratum or translation from the original.
    2. For books compare title page, copyright page, edition, publisher catalog, ISBN and a library record. Cite the edition actually consulted. For a journal or magazine check the issue contents, paper or scan for byline, issue date, volume, pages and listing number. A cover alone does not establish an article's content. Separate the author's text from a vendor's implementation in the same issue.
    3. Verify DOI metadata through Crossref, DataCite or the publisher and follow the resolver to check title and authors. Prefer a verified DOI to a database search link. A missing DOI is preferable to a plausible invention. Use an optional book preview only when it is for the correct edition.
    4. For public implementations identify the creator or handle, original posting date, platform, version, source file, stable URL and modification or fork status. Cite a post rather than the forum home, a script rather than a search page, and a commit or tagged release rather than a moving branch. MQL5, TradingView Pine scripts and forum discussions are useful evidence of practice, not automatic evidence of historical priority or correctness.
    5. Open each link and inspect its destination. A redirect, login screen, soft 404 or unrelated PDF is not verification. Distinguish metadata checked from full text read. Record actual access dates in `urldate` for online records; do not fabricate dates. A paywalled abstract may verify a title, not an unseen derivation. If offline, use verifiable local evidence, flag unresolved items and remove claims that depend on them.
    6. Deduplicate by DOI, then by work, edition, year and author. Keep materially different versions separate. Match every in-text citation to a reference and BibTeX key, and every listed entry to a real use. Avoid padding with unused sources. Cite technical claims where made. Cite brief direct quotations with a page or section/paragraph locator; otherwise paraphrase and identify the source.
    
    ## BibTeX conventions
    
    Use [the commented field patterns](../templates/references.bib) as guidance. Replace all instructional text and omit unknown optional fields. Prefer broadly compatible `@book`, `@article`, `@incollection`, `@inproceedings`, `@techreport` and `@misc` entries. Use `@misc` with `howpublished`, `note` and `url` for posts, software or scripts when classic BibTeX compatibility matters.
    
    - Stable keys such as `SurnameYearShortTitle`; add a meaningful suffix for editions or same-year works. Keys are unique inside the article. Use `Family, Given and Family, Given`; protect a corporate author or handle with another brace pair. Preserve spelling and diacritics.
    - Keep titles in their original language and protect case-sensitive tokens (`{RSI}`, `{MQL5}`, `{FFT}`) with braces. Use `pages = {23--29}`, a numeric `year`, `month = sep` when known, and a bare DOI in `doi`. Store full permanent URLs in `url`. Put access dates in ISO `YYYY-MM-DD`. Never use an access year as the publication year.
    - Escape TeX special characters in text fields (`\&`, `\%`, `\_`); don't corrupt URL or DOI strings. Use balanced braces, commas between fields and no duplicate fields. Validate with an available BibTeX parser or check the structure explicitly. Preserve unknown dates as unknown rather than inserting dummy years.
    
    ## Render APA 7 in Markdown
    
    Validate records before rendering. Parse brace-delimited names and nested title protection, not just lines split on commas. For an authored or edited book check author or editor, title, publisher and year; for a periodical check author, article title, journal and year, then volume, issue and page range or article number where assigned. For a chapter or conference paper add the containing title and applicable editors and publisher. For online records retain the creator, title or identifying text, date when available, medium, host and stable locator. Preserve full post dates for the rendered reference, using `day` alongside `month` and `year` where needed. For a repository include release or commit in `note` and link to that version. Missing information is not permission to fill a field with a guess.
    
    Use `Author (year)` or `(Author, year)`, both surnames for two authors (`and` in prose, `&` in parentheses), first surname plus `et al.` for three or more unless ambiguous. Use `n.d.` for undated works. Order combined parenthetical citations alphabetically, separated by semicolons. For the same authors and year, order by title and use `a`, `b`, etc. consistently. List surnames and initials for up to 20 authors; for 21 or more show the first 19, an ellipsis, then the last. Alphabetize by author, then chronology for identical authors.
    
    Patterns below are **field descriptions**, not sources. Use sentence case for work titles, preserve proper nouns, and retain the journal's title capitalization. Italicize standalone works, journal titles and volume numbers; don't italicize the issue. Render the DOI as a link beginning `https://doi.org/` and omit a closing period after a DOI or URL.
    
    | Work | Reference pattern |
    |---|---|
    | Book | Author, A. A. (Year). *Title: Subtitle* (2nd ed.). Publisher. DOI |
    | Chapter | Author, A. A. (Year). Chapter title. In B. B. Editor (Ed.), *Book title* (pp. xx–yy). Publisher. DOI |
    | Journal | Author, A. A., & Author, B. B. (Year). Article title. *Journal Title, volume*(issue), xx–yy. DOI |
    | Magazine | Author, A. A. (Year, Month). Article title. *Magazine Title, volume*(issue), xx–yy. URL |
    | Proceedings | For published proceedings use the chapter or journal pattern as appropriate. For a presentation give the full dates, *title* [Conference presentation], event, location and URL. |
    | Web page | Author or organization. (Year, Month Day). *Page title*. Site name. URL. Omit site name if identical to author. |
    | Forum or comment | Name or handle. (Year, Month Day). *Post title or first 20 words* [Online forum post]. Forum. Permalink. Identify a comment as such and name the thread. |
    | Software, repository, MQL5 or Pine | Creator. (Year). *Title* (Version) [Computer software] or [Source code]. Repository or platform. DOI or permanent URL. For a dated explanatory article use the web-page pattern instead. |
    
    Show a retrieval date in the rendered APA list only for unarchived material intended to change. Keep routine checks in BibTeX, not an extra “last accessed” suffix on every journal entry. Link directly to the primary work. If only a secondary discussion was available, identify it as such and cite the work actually consulted.
    
    ## Covers and provenance
    
    Look for the exact edition or issue in supplied material, the publisher's catalog or an authorized archive. Prefer a permitted local image and verify reuse terms. Save under `assets/cover-<key>.<ext>` using the actual image format. Keep a modest size and natural aspect ratio; caption with edition/issue, credit, source and applicable license. Identify the bibliographic work separately from the source of its cover when necessary. Do not hotlink, invent a replica, wrap a remote image in SVG or substitute the wrong edition. If rights, source or match cannot be established, omit the image and give the verified catalog link instead. Generated conceptual diagrams and chart exports remain SVG.
    # Language of the encyclopedia
    
    Write for a trader who understands algebra, returns and price charts but may not know what a pole, passband or spectral estimator is. Be precise enough for a researcher to reconstruct the method. A reader looking up one section should find a definition, an explanation and evidence without retracing the author's investigation.
    
    ## Stance and organization
    
    - Begin with a declarative definition, not an epigraph, market anecdote, puzzle, author portrait or question to the reader. Do not stage a discovery. Organize information by subject, not the order in which sources were found.
    - Prefer active verbs with the process as subject: “The normalization removes the amplitude scale.” Use the passive when the operation matters more than the actor. Use names for historical agency. Avoid first-person narration, editorial “we”, conversational asides, jokes, rhetorical suspense and direct instructions to trade.
    - Give the central claim first. Follow with the mechanism, observation or derivation that warrants it, then its boundary. Vary the order when an unfamiliar concept needs an example first. Do not turn this into a repeated paragraph formula.
    - Use present tense for definitions and reproducible properties, past tense for dated developments, and conditional language for effects that depend on data or assumptions. State a mathematical identity directly; do not hedge it as a possibility. Do not promote an observed tendency into a guarantee.
    - Use short descriptive headings. Front-load the discriminating terms: “Initialization with a finite window”, not “A closer look”. Refer to figures and equations by number or name, not by screen position. Avoid filler introductions and recaps.
    
    ## Technical vocabulary
    
    Give the full term before its abbreviation. Use one preferred name thereafter, noting historical synonyms once. Distinguish the indicator, its time series, its plotted representation and a rule based on it. Say whether “period” means window length, cycle duration or sampling interval. Use “samples” for discrete delays; convert to elapsed time only when justified. Keep parameters, color assignments, indices and units consistent across sections.
    
    Introduce new concepts through their effect. For example, define a spectral null as a frequency at which the ideal filter cancels the sinusoidal input; show cancellation, then give the formal condition. Define terms before using them as explanations. Avoid nested nominalizations and excessive qualifiers. A technical entry can be readable without sounding conversational.
    
    Replace unbounded adjectives with comparisons: specify the baseline, quantity, direction, units, conditions and magnitude. “Faster” might mean earlier threshold crossing, shorter rise time or less phase delay. “Significant” requires a stated statistical meaning or a specific practical consequence. Give enough digits to reproduce the observation, not the full floating-point representation.
    
    ## Evidence and analogy
    
    Use distinct language for distinct evidence: “The author proposed …” with a citation; “Substitution gives …” with the decisive step; “In Figure 2 …” with the stimulus and observation. Identify exceptions, competing variants and uncertainty at the point where they affect the claim. A paper describing intended use is not a performance test. State what the computation reveals, what the trader might infer, and why that inference can fail.
    
    Use physical examples to explain cause and effect and philosophical distinctions to explain what can be known. A thermometer illustrates memory; a many-to-one measurement illustrates loss of information. Name the mapped quantities, derive a prediction and identify where the comparison ends. An analogy cannot establish causality, historical intent or profitability. Avoid decorative quotations and personifying an indicator as knowing or deciding.
    
    ## Editing pass
    
    Read the lead, headings, figure captions and conclusion independently. They should describe the same method and variant. Then read a middle section in isolation. Resolve ambiguous pronouns, unexplained symbols, unexplained jumps in the algebra, dangling cross-references and statements that require hovering over a chart. Remove stock phrases such as “in today's dynamic markets”, “it is important to note”, “clearly” and “powerful tool”. Compare the [worked passages](../examples/writing-examples.md) for tone, not wording to copy.
    ✓ • 0ms

## Activity

    $ cd notes/indicators/shared/skills/indicator-description && cat references/mathematics.md; head -12 references/illustration-planning.md; tail -19 references/bibliography.md; cat templates/{study,step-response,frequency-response}.json recipes/step-up.json
    # Mathematics of a reproducible specification
    
    Introduce the operation in words. Define symbols before using them. Use `$...$` inline and `$$` on separate lines around display equations, with blank lines outside. Keep TeX portable; avoid custom macros and raw HTML around mathematics. Label only equations the reader must find again. Render-check subscripts, minus signs, vertical bars in tables, aligned equations and units.
    
    ## A derivation, not a transcription
    
    Set $t$ to a sample index, $x_t$ to the chosen input and $y_t$ to an output. State whether the latest sample is included. Give the batch definition when useful, derive the streaming recurrence, then identify its initial conditions. Explain what each algebraic step buys. Match the actual code's seed, finite window, rounding, clipping and exceptional branches. Separate a steady-state approximation from an exact finite-history result.
    
    For example, an equally weighted trailing mean of length $N$ has
    
    $$
    y_t=\frac{1}{N}\sum_{k=0}^{N-1}x_{t-k},\qquad
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The overlapping terms cancel. A rising mean indicates that the incoming observation exceeds the departing one, not necessarily the preceding one. On $x_t=a+bt$, summing the indices gives $y_t=a+b(t-(N-1)/2)$ after priming. The delay is measured in samples, not automatically minutes.
    
    For a multistage indicator, name each intermediate series and give the order of updates. Specify which states use $t-1$ and which already include the current observation. Distinguish sums from averages, population from sample scaling, and a normalization over bins from one over time. Show the mapping from the intermediate value to every output, including bands or color values. Use piecewise notation for meaningful exceptional cases. State what a missing input does to the state and how the first valid index is counted.
    
    For long derivations, give the assumptions, starting equation, decisive identity, final result and practical consequence in the main section. Put the complete intervening algebra in a named appendix, reuse the same notation and link in both directions. Use `\begin{aligned}` inside `$$` for multiline work; keep explanations outside display blocks. A proof of a steady-state result does not specify the startup algorithm.
    
    ## A useful physics analogy has a failure boundary
    
    For a leaky update $y_t=(1-\alpha)y_{t-1}+\alpha x_t$, identify $x$ with a driving temperature, $y$ with a thermometer and $1-\alpha$ with the fraction of the previous discrepancy retained. A fixed input gives geometric relaxation. For $0<\alpha<1$, matching that fraction to $e^{-\Delta t/\tau}$ yields $\tau=-\Delta t/\log(1-\alpha)$. A clock-time interpretation needs uniform sampling. This is a model of **measurement memory**. It supplies no physical law forcing prices to coast through a turn.
    
    Other productive contrasts: interference versus a spectral estimator's resolving power; position versus a noisy finite-difference velocity; a feedback controller versus a filter observing a market it doesn't control. A smoothed series may look inertial even after an instantaneous price jump. Ask which apparent property belongs to the instrument and which to the market.
    
    ## Checks worth a sentence
    
    - Test a constant, ramp, impulse or short hand-worked sequence. Check dimensions: returns versus prices, variance versus deviation, degrees versus radians, cycles/sample versus samples/cycle.
    - For weights $h_k$, the sum gives the constant-input gain if the series converges. For a normalized causal smoother, the cumulative weights give the unit-step response. Negative weights permit overshoot; they do not guarantee it.
    - For nonlinear operations, keep denominator and saturation branches explicit. An algebraic cancellation may not apply at zero. For a spectrum distinguish a display transformation from the quantity used to estimate the dominant period.
    - Explain the distinction between lag relative to a ramp, phase delay and group delay. Move a long transform or stability calculation into an appendix, but retain its assumptions, one decisive step and the practical consequence in the main text.
    # Figure design for comparable entries
    
    Plan a small set of experiments that lets readers compare indicators without confusing different inputs, time scales or normalization. For each figure specify the question, input and visible interval, exact settings, what stays fixed, output units and one quantity to verify. Name a result that would contradict the proposed explanation. Predictions belong in the plan, measurements in the article.
    
    ## Required evidence
    
    | Reader's question | Experiment | Typical record |
    |---|---|---|
    | How is the reading used, and when can it mislead? | [Market study](indicator-study.md) with input and relevant outputs aligned in time; identify two contrasting intervals. | `s01` |
    | What changes with a parameter? | Compare settings on identical data. Reuse another figure if the comparison is legible; otherwise dedicate a panel or chart. | `s01` or another study |
    | What survives a permanent change? | [Step-up experiment](step-response.md) after priming. Include the input, initial response and tail. | `s02` |
    | Which periodic movements affect the result? | [Linear response](frequency-response.md) or measured responses to [controlled periodic inputs](synthetic-data.md). | `fr01` or `s03` onward |
    
    Patterns below are **field descriptions**, not sources. Use sentence case for work titles, preserve proper nouns, and retain the journal's title capitalization. Italicize standalone works, journal titles and volume numbers; don't italicize the issue. Render the DOI as a link beginning `https://doi.org/` and omit a closing period after a DOI or URL.
    
    | Work | Reference pattern |
    |---|---|
    | Book | Author, A. A. (Year). *Title: Subtitle* (2nd ed.). Publisher. DOI |
    | Chapter | Author, A. A. (Year). Chapter title. In B. B. Editor (Ed.), *Book title* (pp. xx–yy). Publisher. DOI |
    | Journal | Author, A. A., & Author, B. B. (Year). Article title. *Journal Title, volume*(issue), xx–yy. DOI |
    | Magazine | Author, A. A. (Year, Month). Article title. *Magazine Title, volume*(issue), xx–yy. URL |
    | Proceedings | For published proceedings use the chapter or journal pattern as appropriate. For a presentation give the full dates, *title* [Conference presentation], event, location and URL. |
    | Web page | Author or organization. (Year, Month Day). *Page title*. Site name. URL. Omit site name if identical to author. |
    | Forum or comment | Name or handle. (Year, Month Day). *Post title or first 20 words* [Online forum post]. Forum. Permalink. Identify a comment as such and name the thread. |
    | Software, repository, MQL5 or Pine | Creator. (Year). *Title* (Version) [Computer software] or [Source code]. Repository or platform. DOI or permanent URL. For a dated explanatory article use the web-page pattern instead. |
    
    Show a retrieval date in the rendered APA list only for unarchived material intended to change. Keep routine checks in BibTeX, not an extra “last accessed” suffix on every journal entry. Link directly to the primary work. If only a secondary discussion was available, identify it as such and cite the work actually consulted.
    
    ## Covers and provenance
    
    Look for the exact edition or issue in supplied material, the publisher's catalog or an authorized archive. Prefer a permitted local image and verify reuse terms. Save under `assets/cover-<key>.<ext>` using the actual image format. Keep a modest size and natural aspect ratio; caption with edition/issue, credit, source and applicable license. Identify the bibliographic work separately from the source of its cover when necessary. Do not hotlink, invent a replica, wrap a remote image in SVG or substitute the wrong edition. If rights, source or match cannot be established, omit the image and give the verified catalog link instead. Generated conceptual diagrams and chart exports remain SVG.
    {
        "description": "SMA: 10, 20 and 40 samples on the same trades",
        "include": "../../../shared/data/ant-settings.json",
        "layout": { "linearView": "line", "interpolation": "linear", "timeTicksFormat": "%H:%M" },
        "indicators": [
            { "identifier": "simpleMovingAverage", "params": { "length": 10 }, "outputs": { "0": { "color": "#ffb74d" } } },
            { "identifier": "simpleMovingAverage", "params": { "length": 20 }, "outputs": { "0": { "color": "#81c784" } } },
            { "identifier": "simpleMovingAverage", "params": { "length": 40 }, "outputs": { "0": { "color": "#ce93d8" } } }
        ]
    }
    {
        "description": "SMA: settled step from 100 to 110, first changed sample at index 128",
        "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
        "layout": { "nav": false, "volumeInPricePane": false, "interpolation": "linear", "margin": { "right": 36 } },
        "indicators": [
            { "identifier": "simpleMovingAverage", "params": { "length": 10 }, "outputs": { "0": { "color": "#ffb74d" } } },
            { "identifier": "simpleMovingAverage", "params": { "length": 20 }, "outputs": { "0": { "color": "#81c784" } } },
            { "identifier": "simpleMovingAverage", "params": { "length": 40 }, "outputs": { "0": { "color": "#ce93d8" } } }
        ]
    }
    {
        "description": "SMA: smoothing and phase at three window lengths",
        "signalLength": 1024,
        "indicators": [
            { "key": "sma-10", "identifier": "simpleMovingAverage", "params": { "length": 10 } },
            { "key": "sma-20", "identifier": "simpleMovingAverage", "params": { "length": 20 } },
            { "key": "sma-40", "identifier": "simpleMovingAverage", "params": { "length": 40 } }
        ],
        "layout": {
            "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
            "interpolation": "linear", "legend": true,
            "lines": [
                { "series": "sma-10", "color": "#ffb74d" },
                { "series": "sma-20", "color": "#81c784" },
                { "series": "sma-40", "color": "#ce93d8" }
            ],
            "charts": [
                { "title": "Amplitude relative to the first bin", "yMode": "amplitudeDb", "minDb": -65, "maxDb": 5 },
                { "title": "Wrapped phase (ignore response nulls)", "yMode": "phaseDeg", "minDeg": -180, "maxDeg": 180 }
            ]
        }
    }
    {
        "entityKind": "scalar",
        "generatorKind": "step",
        "sampleCount": 384,
        "waveform": { "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
        "step": { "value1": 100, "length1": 128, "value2": 110, "length2": 256 }
    }
    ✓ • 0ms

## Activity

    $ sed -n '51,153p' readme/indicators/john-ehlers/super-smoother/description.md; cat notes/indicators/shared/data/ant-settings.json; rg --files ts/indicators go/indicators py/indicators rs/src/indicators zig/src/indicators | rg -i 'super.?smoother/'
    
    There is no separate smoothing/window parameter. A period below about eight is a useful numerical boundary exercise but does not follow the source's practical short-cycle noise recommendation.
    
    The first finite sample $x_0$ sets $x_{-1}=y_{-1}=y_{-2}=x_0$. Evaluate the recurrence on **every** finite bar, including this first bar. Store those internal values without decimal rounding. The returned outputs for $t=0,1$ are NaN; at $t=2$ and later return the actual recurrence output. Thus `warmup_bars=2` and the first valid bar is bar 3, independent of `period`. `is_primed` becomes true on that third accepted update. This preserves the copied zpano SuperSmoother's seed and output-availability policy.
    
    The article/book equation does not mandate these seeds. AmiBroker's tip seeds its first two output array values from the first two raw values instead; the original EasyLanguage relies on platform histories. These conventions share the recurrence but differ in early outputs. With the shared closes, the master default first visible result is `92.7696354780799`.
    
    Persistent state is one prior input, two prior internal outputs, and an accepted-update counter. It is O(1) storage and O(1) work per update. Compute all terms from old history before shifting the output histories.
    
    ## Calculation flow
    
    ```mermaid
    flowchart TD
        A[Receive scalar] --> B{NaN?}
        B -- Yes --> N[Return NaN; keep state]
        B -- No --> C{Finite?}
        C -- No --> E[Raise ValueError]
        C -- Yes --> D{First accepted bar?}
        D -- Yes --> S[Seed prior input and both outputs with current input]
        D -- No --> F[Compute equation 3-3 using prior state]
        S --> F
        F --> G[Shift histories and increment accepted count]
        G --> H{Count at least 3?}
        H -- No --> I[Return NaN; retain computed internal output]
        H -- Yes --> J[Return computed output]
    ```
    
    ## Precision, source equivalence, and porting contract
    
    All calculations use ordinary Python `float` (IEEE 754 binary64), `math.pi`, and `math.sqrt(2.0)`. Angles passed to `sin`, `cos`, and `tan` are radians. In printed EasyLanguage, trigonometric arguments are degrees: multiply by $\pi/180$ when converting. `x[N]` means the value $N$ bars earlier; it is a historical reference, not a forward array index.
    
    The user explicitly requested full-precision replacements for `1.414`, `.707`, and `3.14159`. Consequently this master reproduces the source **algorithm** with precise constants and the explicit standalone startup described here; it cannot also reproduce every decimal of a platform running the truncated literals. The supplied platforms have differing seeds and input availability. Their historical chart output is not a unique finite-sequence startup oracle. Source recurrences are independently evaluated with the same mathematical constants and declared startup in the accompanying tests.
    
    Do not round coefficients, differences, histories, or intermediate outputs. Serialization alone uses **15 significant decimal digits** (`.15g`), not 15 digits after the decimal point. A port should use a small relative/absolute numerical tolerance for floating-point comparison, for example $10^{-11}$ at ordinary price scales; bit-for-bit equality across different math libraries or fused multiply-add settings is not required. The tests check the complete NaN prefix and every usable output, rather than skipping dozens of bars as the copied legacy tests did.
    
    The indicator accepts one scalar input per `update`. The source examples use the close. It does not choose high/low/median automatically. Zero and negative finite samples are valid. A NaN sample returns NaN and leaves **all** state and priming counters unchanged; the next finite sample follows the preceding finite sample. This treats missing calls as omitted observations, not calendar gaps. Infinite inputs raise `ValueError` before any state is changed. Use `reset()` to clear the entire series state. A primed filter has an available output; its recursive transient need not have settled. Very large periods can approach binary64 coefficient-resolution limits even when they satisfy the finite-period validation.
    
    Each folder is self-contained. Its Python file includes the numeric classes it needs, the embedded 252 closes in `__main__`, and a standard-library-only generator. Numeric code above the fixture-tooling boundary is the code to port; AST parsing, file formatting, and command-line helpers do not belong in an indicator's runtime calculation.
    
    ## Confirmed reference data
    
    The user confirmed the following cases on 2026-10-20. There are 34 combinations across all three masters: 10 SuperSmoother, 12 Roofing, and 12 MESA Stochastic; each indicator is below the requested 64-case limit. Each expected array contains 252 positions aligned with the embedded `INPUT_CLOSE`.
    
    | Array suffix | Parameter values | What it tests |
    | --- | --- | --- |
    | `P2` | `period=2` | Nyquist-period lower boundary: valid coefficients and two hidden startup outputs. |
    | `P3` | `period=3` | Very short period: fast damping and reversal response. |
    | `P5` | `period=5` | Short-period smoothing: rapid response to price changes. |
    | `P8` | `period=8` | Two octaves below Nyquist: short-cycle noise suppression. |
    | `P10` | `period=10` | Article example and book recommendation: ten-bar SuperSmoother. |
    | `P10_5` | `period=10.5` | Fractional period: preserve real-valued coefficients without integer truncation. |
    | `P20` | `period=20` | Monthly-scale smoothing: stronger noise reduction and longer lag. |
    | `P40` | `period=40` | Book Roofing low-pass example: longer smoothing memory. |
    | `P80` | `period=80` | Long-period smoothing: sustained recursive memory. |
    | `P252` | `period=252` | Full-record-length period: long transient with unchanged priming count. |
    
    
    Run the streaming demonstration and regenerate the confirmed fixtures from this folder:
    
    ```bash
    python3 super-smoother.py
    python3 super-smoother.py --generate-reference-data
    python3 test_super_smoother.py
    ```
    
    The generator first writes and rereads Python expected arrays, verifies 252 values and exact serialized 15-digit precision, then propagates those saved values and identical two-line comments to Go, TypeScript, Rust, and Zig. It replaces only its marked generated section on reruns; copied input arrays remain intact. `__main__` embeds the closes and checks they equal the copied Python input before generation. Synthetic constant, ramp, and boundary tests supplement the market-data fixtures.
    
    | Language | File | Expected declaration / NaN |
    | --- | --- | --- |
    | Python | `test_testdata.py` | `EXPECTED_` plus suffix; list / `math.nan` |
    | Go | `testdata_test.go` | `expected` plus suffix; `[]float64` / `math.NaN()`; package `supersmoother` |
    | TypeScript | `testdata.ts` | `export const expected` plus suffix; `number[]` / `NaN` |
    | Rust | `testdata.rs` | `pub fn expected_` plus lowercase suffix; `Vec<f64>` / `f64::NAN` |
    | Zig | `testdata.zig` | `pub fn expected` plus suffix; `[252]f64` with `return` / `nan` |
    
    Decimal parameter points are underscores: 10.5 becomes `10_5`; booleans in suffixes are 0/1. Python suffixes follow `EXPECTED_P10`, `EXPECTED_LP10_HP48_PO2_ZM0`, or `EXPECTED_N20_LP10_HP48` as appropriate. Other-language fixture comments reproduce the Python descriptions and parameter names verbatim. The copied Rust inputs stay inside their `#[cfg(test)] pub mod testdata`; expected functions are at file scope. Use both scopes as needed in a port's tests.
    
    The accompanying tests extract original expressions from the supplied sources and compare every output against an independent batch calculation with precise constants and the specified startup. They also check the 15-digit Python values, all four translations including NaNs and comments, invalid parameters, reset behavior, and NaN state preservation. Source expressions are reproduced in this document; if source files are unavailable after copying the folder, the tests fall back to these code blocks.
    
    ## References and BibTeX
    
    - John F. Ehlers, *Cycle Analytics for Traders: Advanced Technical Trading Concepts*, Wiley, 2013. [Book record](../../2013-cycle-analytics-for-traders/toc.md), [chapter 3](../../2013-cycle-analytics-for-traders/ch3.md), [chapter 4](../../2013-cycle-analytics-for-traders/ch4.md), [chapter 7](../../2013-cycle-analytics-for-traders/ch7.md), and [chapter 17](../../2013-cycle-analytics-for-traders/ch17.md). Relevant equations and code are reproduced below so a conversion agent does not need these files.
    - John F. Ehlers, “Predictive And Successful Indicators,” *Technical Analysis of STOCKS & COMMODITIES* 32(1), January 2014, pp. 16–25. [Local article](../../tasc/2014-01-predictive-and-successful-indicators/content.md), [published PDF](https://technical.traders.com/archive/article.asp?file=\V32\C01\692EHLE.pdf).
    - *Traders' Tips*, January 2014. [Local collection](../../tasc/2014-01-predictive-and-successful-indicators/tips/tips.md), [published collection](https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html). TradeStation reproduces the recurrences; eSignal checks history availability; AmiBroker uses different initial array seeds.
    - R. W. Hamming, *Digital Filters*, third edition, Prentice Hall, 1997, cited by Ehlers in chapter 3 for the smoothing-filter background.
    - The [initial implementation investigation](../../tasc/2014-01-predictive-and-successful-indicators/implementation-comparison.md) compared the copied zpano implementations. It is a project audit, not an additional mathematical authority.
    
    ```bibtex
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
      note      = {Chapter 3, equation 3-3; chapter 4, high-pass transfer functions;
                   chapter 7, listings 7-1 through 7-4; chapter 17, oscillator timing}
    }
    @article{ehlers2014predictive,
      author  = {Ehlers, John F.},
      title   = {Predictive And Successful Indicators},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      volume  = {32},
    {
      "data": {
        "dataTimeZone": "local",
        "file": "./ant.csv",
        "type": "trade",
        "delimiter": ";",
        "hasHeader": false,
        "key": "ant",
        "mnemonic": "ANT@NASDAQ-GS, US03703U1079, 1min",
        "description": "Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session",
        "from": null,
        "to": null,
        "last": 2048,
        "warmup": true
      },
      "layout": {
        "margin": {
          "left": 0,
          "top": 5,
          "right": 35,
          "bottom": 5
        },
        "selection": {
          "from": "2026-12-11 09:15",
          "to": "2026-12-11 16:15"
        },
        "pricePane": {
          "annotations": [
            {
              "type": "zone-daily",
              "timeZone": "local",
              "zones": [
                {
                  "from": "09:30",
                  "to": "16:00",
                  "color": "rgba(33, 150, 243, 0.07)"
                }
              ]
            },
            {
              "type": "vline-daily",
              "timeZone": "local",
              "width": 3,
              "times": [
                {
                  "time": "20:00",
                  "color": "rgba(33, 150, 243, 0.07)"
                }
              ]
            }
          ]
        },
        "width": "100%",
        "widthMin": 600,
        "axisLeft": true,
        "axisRight": false,
        "crosshair": true,
        "volumeInPricePane": true,
        "volumeLogScale": true,
        "nav": true,
        "timeTicksFormat": "%Y-%m-%d",
        "timeAnnotationFormat": "%Y-%m-%d %H:%M",
        "pricePaneHeight": 300,
        "indicatorPaneHeight": 80,
        "heatmapPaneHeight": 120,
        "interpolation": "linear"
      }
    }
    rs/src/indicators/john_ehlers/super_smoother/super_smoother.rs
    rs/src/indicators/john_ehlers/super_smoother/testdata.rs
    rs/src/indicators/john_ehlers/super_smoother/mod.rs
    zig/src/indicators/john_ehlers/super_smoother/testdata.zig
    zig/src/indicators/john_ehlers/super_smoother/super_smoother.zig
    zig/src/indicators/john_ehlers/adaptive_super_smoother/adaptive_super_smoother.zig
    zig/src/indicators/john_ehlers/adaptive_super_smoother/testdata.zig
    py/indicators/john_ehlers/super_smoother/test_super_smoother.py
    py/indicators/john_ehlers/super_smoother/test_testdata.py
    py/indicators/john_ehlers/super_smoother/output.py
    py/indicators/john_ehlers/super_smoother/__init__.py
    py/indicators/john_ehlers/super_smoother/super_smoother.py
    py/indicators/john_ehlers/super_smoother/params.py
    go/indicators/johnehlers/supersmoother/output.go
    go/indicators/johnehlers/supersmoother/supersmoother_test.go
    go/indicators/johnehlers/supersmoother/testdata_test.go
    go/indicators/johnehlers/supersmoother/output_test.go
    go/indicators/johnehlers/supersmoother/params.go
    go/indicators/johnehlers/supersmoother/supersmoother.go
    py/indicators/john_ehlers/adaptive_super_smoother/test_adaptive_super_smoother.py
    py/indicators/john_ehlers/adaptive_super_smoother/test_testdata.py
    py/indicators/john_ehlers/adaptive_super_smoother/adaptive_super_smoother.py
    py/indicators/john_ehlers/adaptive_super_smoother/output.py
    py/indicators/john_ehlers/adaptive_super_smoother/__init__.py
    py/indicators/john_ehlers/adaptive_super_smoother/params.py
    rs/src/indicators/john_ehlers/adaptive_super_smoother/adaptive_super_smoother.rs
    go/indicators/johnehlers/adaptivesupersmoother/output.go
    go/indicators/johnehlers/adaptivesupersmoother/adaptivesupersmoother_test.go
    go/indicators/johnehlers/adaptivesupersmoother/testdata_test.go
    go/indicators/johnehlers/adaptivesupersmoother/output_test.go
    go/indicators/johnehlers/adaptivesupersmoother/params.go
    go/indicators/johnehlers/adaptivesupersmoother/adaptivesupersmoother.go
    rs/src/indicators/john_ehlers/adaptive_super_smoother/testdata.rs
    rs/src/indicators/john_ehlers/adaptive_super_smoother/mod.rs
    ts/indicators/john-ehlers/adaptive-super-smoother/adaptive-super-smoother.spec.ts
    ts/indicators/john-ehlers/adaptive-super-smoother/output.ts
    ts/indicators/john-ehlers/adaptive-super-smoother/adaptive-super-smoother.ts
    ts/indicators/john-ehlers/adaptive-super-smoother/testdata.ts
    ts/indicators/john-ehlers/adaptive-super-smoother/params.ts
    ts/indicators/john-ehlers/super-smoother/super-smoother.ts
    ts/indicators/john-ehlers/super-smoother/output.ts
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts
    ts/indicators/john-ehlers/super-smoother/testdata.ts
    ts/indicators/john-ehlers/super-smoother/params.ts
    ✓ • 0ms

## Activity

    $ sed -n '92,212p' readme/indicators/john-ehlers/super-smoother/description.md
    The user confirmed the following cases on 2026-10-20. There are 34 combinations across all three masters: 10 SuperSmoother, 12 Roofing, and 12 MESA Stochastic; each indicator is below the requested 64-case limit. Each expected array contains 252 positions aligned with the embedded `INPUT_CLOSE`.
    
    | Array suffix | Parameter values | What it tests |
    | --- | --- | --- |
    | `P2` | `period=2` | Nyquist-period lower boundary: valid coefficients and two hidden startup outputs. |
    | `P3` | `period=3` | Very short period: fast damping and reversal response. |
    | `P5` | `period=5` | Short-period smoothing: rapid response to price changes. |
    | `P8` | `period=8` | Two octaves below Nyquist: short-cycle noise suppression. |
    | `P10` | `period=10` | Article example and book recommendation: ten-bar SuperSmoother. |
    | `P10_5` | `period=10.5` | Fractional period: preserve real-valued coefficients without integer truncation. |
    | `P20` | `period=20` | Monthly-scale smoothing: stronger noise reduction and longer lag. |
    | `P40` | `period=40` | Book Roofing low-pass example: longer smoothing memory. |
    | `P80` | `period=80` | Long-period smoothing: sustained recursive memory. |
    | `P252` | `period=252` | Full-record-length period: long transient with unchanged priming count. |
    
    
    Run the streaming demonstration and regenerate the confirmed fixtures from this folder:
    
    ```bash
    python3 super-smoother.py
    python3 super-smoother.py --generate-reference-data
    python3 test_super_smoother.py
    ```
    
    The generator first writes and rereads Python expected arrays, verifies 252 values and exact serialized 15-digit precision, then propagates those saved values and identical two-line comments to Go, TypeScript, Rust, and Zig. It replaces only its marked generated section on reruns; copied input arrays remain intact. `__main__` embeds the closes and checks they equal the copied Python input before generation. Synthetic constant, ramp, and boundary tests supplement the market-data fixtures.
    
    | Language | File | Expected declaration / NaN |
    | --- | --- | --- |
    | Python | `test_testdata.py` | `EXPECTED_` plus suffix; list / `math.nan` |
    | Go | `testdata_test.go` | `expected` plus suffix; `[]float64` / `math.NaN()`; package `supersmoother` |
    | TypeScript | `testdata.ts` | `export const expected` plus suffix; `number[]` / `NaN` |
    | Rust | `testdata.rs` | `pub fn expected_` plus lowercase suffix; `Vec<f64>` / `f64::NAN` |
    | Zig | `testdata.zig` | `pub fn expected` plus suffix; `[252]f64` with `return` / `nan` |
    
    Decimal parameter points are underscores: 10.5 becomes `10_5`; booleans in suffixes are 0/1. Python suffixes follow `EXPECTED_P10`, `EXPECTED_LP10_HP48_PO2_ZM0`, or `EXPECTED_N20_LP10_HP48` as appropriate. Other-language fixture comments reproduce the Python descriptions and parameter names verbatim. The copied Rust inputs stay inside their `#[cfg(test)] pub mod testdata`; expected functions are at file scope. Use both scopes as needed in a port's tests.
    
    The accompanying tests extract original expressions from the supplied sources and compare every output against an independent batch calculation with precise constants and the specified startup. They also check the 15-digit Python values, all four translations including NaNs and comments, invalid parameters, reset behavior, and NaN state preservation. Source expressions are reproduced in this document; if source files are unavailable after copying the folder, the tests fall back to these code blocks.
    
    ## References and BibTeX
    
    - John F. Ehlers, *Cycle Analytics for Traders: Advanced Technical Trading Concepts*, Wiley, 2013. [Book record](../../2013-cycle-analytics-for-traders/toc.md), [chapter 3](../../2013-cycle-analytics-for-traders/ch3.md), [chapter 4](../../2013-cycle-analytics-for-traders/ch4.md), [chapter 7](../../2013-cycle-analytics-for-traders/ch7.md), and [chapter 17](../../2013-cycle-analytics-for-traders/ch17.md). Relevant equations and code are reproduced below so a conversion agent does not need these files.
    - John F. Ehlers, “Predictive And Successful Indicators,” *Technical Analysis of STOCKS & COMMODITIES* 32(1), January 2014, pp. 16–25. [Local article](../../tasc/2014-01-predictive-and-successful-indicators/content.md), [published PDF](https://technical.traders.com/archive/article.asp?file=\V32\C01\692EHLE.pdf).
    - *Traders' Tips*, January 2014. [Local collection](../../tasc/2014-01-predictive-and-successful-indicators/tips/tips.md), [published collection](https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html). TradeStation reproduces the recurrences; eSignal checks history availability; AmiBroker uses different initial array seeds.
    - R. W. Hamming, *Digital Filters*, third edition, Prentice Hall, 1997, cited by Ehlers in chapter 3 for the smoothing-filter background.
    - The [initial implementation investigation](../../tasc/2014-01-predictive-and-successful-indicators/implementation-comparison.md) compared the copied zpano implementations. It is a project audit, not an additional mathematical authority.
    
    ```bibtex
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
      note      = {Chapter 3, equation 3-3; chapter 4, high-pass transfer functions;
                   chapter 7, listings 7-1 through 7-4; chapter 17, oscillator timing}
    }
    @article{ehlers2014predictive,
      author  = {Ehlers, John F.},
      title   = {Predictive And Successful Indicators},
      journal = {Technical Analysis of STOCKS \& COMMODITIES},
      volume  = {32},
      number  = {1},
      pages   = {16--25},
      year    = {2014},
      month   = jan,
      url     = {https://technical.traders.com/archive/article.asp?file=\V32\C01\692EHLE.pdf}
    }
    @misc{traderstips2014january,
      author       = {{Technical Analysis of STOCKS \& COMMODITIES}},
      title        = {Traders' Tips: Predictive And Successful Indicators},
      year         = {2014},
      month        = jan,
      howpublished = {Online},
      url          = {https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html},
      note         = {TradeStation, eSignal, and AmiBroker implementations supplied locally}
    }
    @book{hamming1997digital,
      author    = {Hamming, Richard W.},
      title     = {Digital Filters},
      edition   = {3},
      publisher = {Prentice Hall},
      address   = {Upper Saddle River, NJ},
      year      = {1997},
      note      = {Page 49; cited in Ehlers chapter 3}
    }
    ```
    
    ## Original source mathematics and code
    
    The following source material is reproduced without changing its mathematical expressions. The supplied transcription of preceding equations 3-1 and 3-2 also contains unusual signs and a factor 1.25; these are preserved as source text and are not used by this master. Equation 3-3 and the article sidebar agree on the implemented recurrence. Printed coefficient approximations and degree angles remain visible here for audit; the master implementation uses the precise radian equations above. Image links are omitted.
    
    ### Book chapter 3: SuperSmoother derivation and applications
    
    One of the advantages of recursive filters is that the transition between the pass band and the stop band can be much sharper compared to that of the nonrecursive filters. As a matter of computational simplicity, the critical period of the filter can be established independently from the degree of the filter. On the downside, recursive filters don’t have the same delay at all frequencies. This variable delay across the spectrum leads to dispersion distortion of the output waveform. Most of the dispersion occurs at those frequency components that have been attenuated, so the effect of the distortion is a relatively minor one.
    
    A Butterworth filter is a favorite analog filter because its frequency response is maximally flat, near zero frequency. Years ago, I translated analog Butterworth filters to their digital approximations having like degrees in the numerator and denominator of the transfer response. The transfer response is characterized by a single variable: the critical period. The critical period is that where the output is attenuated by $3$ dB relative to the input data.
    
    The digital Butterworth filter approximations included numerators whose coefficients were $[1 2 1] and [1 3 3 1]$ for two- and three-pole con- figurations, respectively. However, for applications to trading, I noted that the primary contribution of the numerator terms was to increase the filter lag. So I created modified versions simply by deleting all but the constant term in the numerator of the Butterworth transfer response.
    
    The equations for the two-pole modified Butterworth filter are:
    
    $$\begin{aligned}
    a &= e^{-1.414 \cdot 3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.414 \cdot 1.25 \cdot 180 / \text{Period}) \\
    c_2 &= b \\
    c_3 &= -a \cdot a \\
    c_1 &= 1 - c_2 - c_3 \\
    \text{Output} &= c_1 \cdot \text{Input} - c_2 \cdot \text{Output}[1] - c_3 \cdot \text{Output}[2]
    \end{aligned}$$
    
    (3-1)
    
    The equations for the three-pole modified Butterworth filter are:
    
    $$\begin{aligned}
    a &= e^{-3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.738 \cdot 180 / \text{Period}) \\
    c &= a \cdot a \\
    d_2 &= b + c \\
    d_3 &= -(c + b \cdot c) \\
    ✓ • 0ms

## Activity

    $ sed -n '213,274p' readme/indicators/john-ehlers/super-smoother/description.md; cat ts/indicators/john-ehlers/super-smoother/{params,super-smoother,output}.ts; ls ../znote/inputs/john-ehlers/ 2>/dev/null | head; ls readme/indicators/{2013-cycle-analytics-for-traders,tasc} 2>/dev/null; git status --short
    d_4 &= c \cdot c \\
    d_1 &= 1 - d_2 - d_3 - d_4 \\
    \text{Output} &= d_1 \cdot \text{Input} - d_2 \cdot \text{Output}[1] - d_3 \cdot \text{Output}[2] - d_4 \cdot \text{Output}[3]
    \end{aligned}$$
    
    (3-2)
    
    The frequency responses for two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle are shown in ­Figure 3.8. The three-pole version gives about 6 dB more attenuation at the Nyquist frequency than the two-pole version. That means the output wave amplitude of the three-pole version would be half the wave amplitude at the Nyquist frequency. In some applications, this difference in filtered amplitude could be important.
    
    **Figure 3.8** *Frequency Response of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    
    The delay of the two- and three-pole modified Butterworth filters whose critical period was set at a 10-bar cycle is shown in Figure 3.9. The price to be paid for the additional rejection band attenuation is an increase of almost two bars of additional delay near the critical period. In addition, there is greater percentage dispersion distortion across the pass band.
    
    Having obtained good filtering with minimum delay and minimum delay distortion, it is relatively easy to obtain a zero in the transfer response at the Nyquist frequency by adding a two-element moving average in the numerator. The delay cost is only half a bar, and that cost seems worth it. By doing this, a filter I call the SuperSmoother is created. The equations for the SuperSmoother filter are:
    
    $$\begin{aligned}
    a &= e^{-1.414 \cdot 3.14159 / \text{Period}} \\
    b &= 2 a \cos(1.414 \cdot 180 / \text{Period}) \\
    c_2 &= b \\
    c_3 &= -a \cdot a \\
    c_1 &= 1 - c_2 - c_3 \\
    \text{Output} &= c_1 \cdot (\text{Input} + \text{Input}[1]) / 2 + c_2 \cdot \text{Output}[1] + c_3 \cdot \text{Output}[2]
    \end{aligned}$$
    
    (3-3)
    
    **Figure 3.9** *Lags of Two- and Three-Pole Modified Butterworth Filters Where Period = 10*
    
    The frequency response of the SuperSmoother filter where the critical period is set to $10$ is shown in Figure 3.10.
    
    **Figure 3.10** *Frequency Response of a SuperSmoother Filter Where Period = 10*
    
    ## SuperSmoother Filter Applications
    
    A SuperSmoother filter is used anytime a moving average of any type would otherwise be used, with the result that the SuperSmoother filter output would have substantially less lag for an equivalent amount of smoothing produced by the moving average. For example, a five-bar SMA has a cutoff period of approximately 10 bars and has two bars of lag. A SuperSmoother filter with a cutoff period of 10 bars has a lag a half bar larger than the two-pole modified Butterworth filter shown in Figure 3.9. Therefore, such a SuperSmoother filter has a maximum lag of approximately 1.5 bars and even less lag into the attenuation band of the filter. The differential in lag between moving average and SuperSmoother filter outputs becomes even larger when the cutoff periods are larger.
    
    Market data contain noise, and removal of noise is the reason for using smoothing filters. In fact, market data contain several kinds of noise. I’ll group one kind of noise as systemic, caused by the random events of trades being exercised. A second kind of noise is aliasing noise, caused by the use of sampled data. Aliasing noise is the dominant term in the data for shorter cycle periods.
    
    It is easy to think of market data as being a continuous waveform, but it is not. Using the closing price as representative for that bar constitutes one sample point. It doesn’t matter if you are using an average of the high and low instead of the close, you are still getting one sample per bar. Since sampled data is being used, there are some DSP aspects that must be considered. For example, the shortest analysis period that is possible (without aliasing) $2$ is a two-bar cycle. This is called the Nyquist frequency, $0.5$ cycles per sample. A perfect two-bar sine wave cycle sampled at the peaks becomes a square wave due to sampling. However, sampling at the cycle peaks cannot be guaranteed, and the interference between the sampling frequency and the data frequency creates the aliasing noise. The noise is reduced as the data period is longer. For example, a four-bar cycle means there are four samples per cycle. Because there are more samples, the sampled data are a better replica of the sine wave component. The replica is better yet for an eight-bar data component. The improved fidelity of the sampled data means the aliasing noise is reduced at longer and longer cycle periods. The rate of reduction is $6$ dB per octave. My experience is that the systemic noise rarely is more than $10$ dB below the level of cyclic information, so that we create two conditions for effective smoothing of aliasing noise:
    
    1. It is difficult to use cycle periods shorter that two octaves below the Nyquist frequency. That is, an eight-bar cycle component has a quantization noise level 12 dB below the noise level at the Nyquist frequency. Longer cycle components therefore have a systemic noise level that ­exceeds the aliasing noise level.
    2. A smoothing filter should have sufficient selectivity to reduce aliasing noise below the systemic noise level. Since aliasing noise increases at the rate of $6$ dB per octave above a selected filter cutoff frequency and since the SuperSmoother attenuation rate is $12$ dB per octave, the SuperSmoother filter is an effective tool to virtually eliminate aliasing noise in the output signal.
    
    I urge readers to universally adapt the SuperSmoother filter set to a cutoff period of $10$ bars or so on all data to attenuate aliasing noise. The output of the SuperSmoother filter can be used directly as an indicator or as the sampled data fed to any other indicator.
    
    ## EasyLanguage Code To Compute The SuperSmoother Filter
    
    ```easylanguage
    {
      SuperSmoother filter
      © 2013 John F. Ehlers
    }
    Vars: a1(0), b1(0), c1(0), c2(0), c3(0), Filt(0);
    
    a1 = expvalue(-1.414*3.14159 / 10);
    b1 = 2*a1*Cosine(1.414*180 / 10);
    c2 = b1;
    c3 = -a1*a1;
    c1 = 1 - c2 - c3;
    
    Filt = c1*(Close + Close[1]) / 2 + c2*Filt[1] + c3*Filt[2];
    
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Describes parameters to create an instance of Ehlers' SuperSmoother indicator. */
    export interface SuperSmootherParams {
        /** Shortest cycle period in bars (>= 2). Default: 10. */
        shortestCyclePeriod?: number;
    
        /** Bar component used when updating with a bar sample; undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used when updating with a quote sample; undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used when updating with a trade sample; undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = SuperSmootherParams;
    
    export function defaultParams(): SuperSmootherParams {
        return { shortestCyclePeriod: 10 };
    }
    
    export function formatNumber(value: number): string {
        const normalized = Object.is(value, -0) ? 0 : value;
        return String(normalized);
    }
    
    export function superSmootherMnemonic(params?: SuperSmootherParams): string {
        const shortest = params?.shortestCyclePeriod ?? 10;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const suffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `ss(${formatNumber(shortest)}${suffix})`;
    }
    import { buildMetadata } from '../../core/build-metadata';
    import { IndicatorIdentifier } from '../../core/indicator-identifier';
    import { IndicatorMetadata } from '../../core/indicator-metadata';
    import { LineIndicator } from '../../core/line-indicator';
    import { SuperSmootherParams, defaultParams, superSmootherMnemonic } from './params';
    
    export { SuperSmootherParams, defaultParams, superSmootherMnemonic };
    
    function smootherCoefficients(period: number): [number, number, number] {
        const smootherAngle = (Math.SQRT2 * Math.PI) / period;
        const a1 = Math.exp(-smootherAngle);
        const c2 = 2 * a1 * Math.cos(smootherAngle);
        const c3 = -a1 * a1;
        return [1 - c2 - c3, c2, c3];
    }
    
    /**
     * Ehlers' two-pole SuperSmoother low-pass filter with a zero at the two-bar Nyquist period.
     */
    export class SuperSmoother extends LineIndicator {
        private readonly warmupCount = 2;
        private readonly c1: number;
        private readonly c2: number;
        private readonly c3: number;
    
        private count = 0;
        private input1 = 0;
        private output1 = 0;
        private output2 = 0;
        private currentValue = Number.NaN;
    
        public static default(): SuperSmoother {
            return new SuperSmoother(defaultParams());
        }
    
        public static fromParams(params?: SuperSmootherParams): SuperSmoother {
            return new SuperSmoother(params);
        }
    
        public constructor(params?: SuperSmootherParams) {
            super();
    
            const shortest = params?.shortestCyclePeriod ?? 10;
            if (typeof shortest !== 'number' || !Number.isFinite(shortest) || shortest < 2) {
                throw new Error('shortestCyclePeriod must be finite and at least 2 bars');
            }
    
            this.mnemonic = superSmootherMnemonic(params);
            this.description = 'Super Smoother ' + this.mnemonic;
            this.barComponent = params?.barComponent;
            this.quoteComponent = params?.quoteComponent;
            this.tradeComponent = params?.tradeComponent;
    
            [this.c1, this.c2, this.c3] = smootherCoefficients(shortest);
            this.reset();
        }
    
        /** Clears all streaming histories and priming state while preserving configuration. */
        public reset(): void {
            this.count = 0;
            this.input1 = 0;
            this.output1 = 0;
            this.output2 = 0;
            this.currentValue = Number.NaN;
            this.primed = false;
        }
    
        /** Returns the number of initial NaN outputs before priming. */
        public warmupBars(): number {
            return this.warmupCount;
        }
    
        /** Returns the latest calculated scalar value (NaN before priming). */
        public value(): number {
            return this.currentValue;
        }
    
        /** Describes the output data of the indicator. */
        public metadata(): IndicatorMetadata {
            return buildMetadata(IndicatorIdentifier.SuperSmoother, this.mnemonic, this.description, [
                { mnemonic: this.mnemonic, description: this.description },
            ]);
        }
    
        /** Consumes one scalar sample and returns the current SuperSmoother value. */
        public update(sample: number): number {
            if (typeof sample !== 'number') {
                throw new Error('sample must be finite or NaN');
            }
            if (Number.isNaN(sample)) {
                return Number.NaN;
            }
            if (!Number.isFinite(sample)) {
                throw new Error('sample must be finite or NaN');
            }
    
            if (this.count === 0) {
                this.input1 = sample;
                this.output1 = sample;
                this.output2 = sample;
            }
    
            const output = (this.c1 * (sample + this.input1)) / 2 + this.c2 * this.output1 + this.c3 * this.output2;
            this.input1 = sample;
            this.output2 = this.output1;
            this.output1 = output;
            this.count += 1;
    
            if (this.count > this.warmupCount) {
                this.primed = true;
                this.currentValue = output;
                return output;
            }
            return Number.NaN;
        }
    }
    /** Enumerates outputs of the Super Smoother indicator. */
    export enum SuperSmootherOutput {
    
      /** The calculated value of the super smoother. */
      SuperSmootherValue = 0,
    }
    1992-mesa-and-trading-market-cycles
    2001-rocket-science-for-traders
    2004-cybernetic-analysis-for-stocks-and-futures
    2013-cycle-analytics-for-traders
    indicators.md
    prepared-for-conversion
    rocket-science-made-easy
    tasc
    validation-guide.md
    ?? codex-session-01a2c85f-6fe7-7143-b40a-2eebcd822eb6.md
    ✓ • 0ms

## Activity

    $ cat go/indicators/johnehlers/supersmoother/{params,supersmoother}.go; cat py/indicators/john_ehlers/super_smoother/{params,super_smoother}.py; cat ts/indicators/john-ehlers/super-smoother/params.ts
    package supersmoother
    
    import (
        "fmt"
    
        "zpano/entities"
        "zpano/indicators/core"
    )
    
    // Params describes parameters to create an instance of the SuperSmoother indicator.
    //
    // Explicit zero values are NOT substituted with defaults; use [DefaultParams]
    // to obtain Ehlers' TASC settings.
    type Params struct {
        // ShortestCyclePeriod is the shortest cycle period in bars (>= 2). Default: 10.
        ShortestCyclePeriod float64
    
        // BarComponent indicates the component of a bar to use when updating with a bar sample.
        // If zero, DefaultBarComponent (Close) is used and omitted from the mnemonic.
        BarComponent entities.BarComponent
    
        // QuoteComponent indicates the component of a quote to use when updating with a quote sample.
        // If zero, DefaultQuoteComponent (Mid) is used and omitted from the mnemonic.
        QuoteComponent entities.QuoteComponent
    
        // TradeComponent indicates the component of a trade to use when updating with a trade sample.
        // If zero, DefaultTradeComponent (Price) is used and omitted from the mnemonic.
        TradeComponent entities.TradeComponent
    }
    
    // DefaultParams returns a [Params] value populated with Ehlers' January 2014 article defaults.
    func DefaultParams() *Params {
        return &Params{
            ShortestCyclePeriod: 10,
        }
    }
    
    func formatNumber(value float64) string {
        if value == 0 {
            value = 0
        }
        return fmt.Sprintf("%g", value)
    }
    
    // Mnemonic returns the indicator mnemonic for p.
    func (p Params) Mnemonic() string {
        barComp := p.BarComponent
        if barComp == 0 {
            barComp = entities.DefaultBarComponent
        }
        quoteComp := p.QuoteComponent
        if quoteComp == 0 {
            quoteComp = entities.DefaultQuoteComponent
        }
        tradeComp := p.TradeComponent
        if tradeComp == 0 {
            tradeComp = entities.DefaultTradeComponent
        }
        suffix := core.ComponentTripleMnemonic(barComp, quoteComp, tradeComp)
        return fmt.Sprintf("ss(%s%s)", formatNumber(p.ShortestCyclePeriod), suffix)
    }
    package supersmoother
    
    import (
        "errors"
        "fmt"
        "math"
        "sync"
    
        "zpano/entities"
        "zpano/indicators/core"
    )
    
    // SuperSmoother implements Ehlers' two-pole SuperSmoother low-pass filter with a zero at the two-bar Nyquist period.
    type SuperSmoother struct {
        mu sync.RWMutex
        core.LineIndicator
    
        warmupBars int
        c1         float64
        c2         float64
        c3         float64
    
        count        int
        input1       float64
        output1      float64
        output2      float64
        currentValue float64
    }
    
    func smootherCoefficients(period float64) (float64, float64, float64) {
        smootherAngle := math.Sqrt2 * math.Pi / period
        a1 := math.Exp(-smootherAngle)
        c2 := 2.0 * a1 * math.Cos(smootherAngle)
        c3 := -a1 * a1
        return 1.0 - c2 - c3, c2, c3
    }
    
    // NewSuperSmootherDefault creates a SuperSmoother with Ehlers' default parameters.
    func NewSuperSmootherDefault() (*SuperSmoother, error) {
        return NewSuperSmoother(DefaultParams())
    }
    
    // NewSuperSmoother returns an instance of the indicator created using supplied parameters.
    func NewSuperSmoother(params *Params) (*SuperSmoother, error) {
        const (
            invalid = "invalid super smoother parameters"
            fmts    = "%s: %s"
            fmtw    = "%s: %w"
        )
    
        if params == nil {
            params = DefaultParams()
        }
    
        shortest := params.ShortestCyclePeriod
        if math.IsNaN(shortest) || math.IsInf(shortest, 0) || shortest < 2.0 {
            return nil, fmt.Errorf(fmts, invalid, "shortest_cycle_period must be finite and at least 2 bars")
        }
    
        barComp := params.BarComponent
        if barComp == 0 {
            barComp = entities.DefaultBarComponent
        }
        quoteComp := params.QuoteComponent
        if quoteComp == 0 {
            quoteComp = entities.DefaultQuoteComponent
        }
        tradeComp := params.TradeComponent
        if tradeComp == 0 {
            tradeComp = entities.DefaultTradeComponent
        }
    
        barFunc, err := entities.BarComponentFunc(barComp)
        if err != nil {
            return nil, fmt.Errorf(fmtw, invalid, err)
        }
        quoteFunc, err := entities.QuoteComponentFunc(quoteComp)
        if err != nil {
            return nil, fmt.Errorf(fmtw, invalid, err)
        }
        tradeFunc, err := entities.TradeComponentFunc(tradeComp)
        if err != nil {
            return nil, fmt.Errorf(fmtw, invalid, err)
        }
    
        c1, c2, c3 := smootherCoefficients(shortest)
        mnemonic := params.Mnemonic()
        description := "Super Smoother " + mnemonic
    
        filter := &SuperSmoother{
            warmupBars:   2,
            c1:           c1,
            c2:           c2,
            c3:           c3,
            currentValue: math.NaN(),
        }
        filter.LineIndicator = core.NewLineIndicator(
            mnemonic,
            description,
            barFunc,
            quoteFunc,
            tradeFunc,
            filter.Update,
        )
        return filter, nil
    }
    
    // Reset clears all streaming histories and priming state while preserving configuration.
    func (s *SuperSmoother) Reset() {
        s.mu.Lock()
        defer s.mu.Unlock()
    
        s.count = 0
        s.input1 = 0
        s.output1 = 0
        s.output2 = 0
        s.currentValue = math.NaN()
    }
    
    // WarmupBars returns the number of initial NaN outputs before priming.
    func (s *SuperSmoother) WarmupBars() int {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.warmupBars
    }
    
    // Value returns the latest calculated scalar value (NaN before priming).
    func (s *SuperSmoother) Value() float64 {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.currentValue
    }
    
    // IsPrimed indicates whether the indicator has produced at least one primed output.
    func (s *SuperSmoother) IsPrimed() bool {
        s.mu.RLock()
        defer s.mu.RUnlock()
    
        return s.count > s.warmupBars
    }
    
    // Metadata describes the output data of the indicator.
    func (s *SuperSmoother) Metadata() core.Metadata {
        return core.BuildMetadata(
            core.SuperSmoother,
            s.LineIndicator.Mnemonic,
            s.LineIndicator.Description,
            []core.OutputText{
                {Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
            },
        )
    }
    
    // TryUpdate consumes one scalar sample and returns an error if sample is infinite.
    func (s *SuperSmoother) TryUpdate(sample float64) (float64, error) {
        s.mu.Lock()
        defer s.mu.Unlock()
    
        if math.IsNaN(sample) {
            return math.NaN(), nil
        }
        if math.IsInf(sample, 0) {
            return math.NaN(), errors.New("sample must be finite or NaN")
        }
    
        if s.count == 0 {
            s.input1 = sample
            s.output1 = sample
            s.output2 = sample
        }
    
        output := s.c1*(sample+s.input1)/2.0 + s.c2*s.output1 + s.c3*s.output2
        s.input1 = sample
        s.output2 = s.output1
        s.output1 = output
        s.count++
    
        if s.count > s.warmupBars {
            s.currentValue = output
            return output, nil
        }
        return math.NaN(), nil
    }
    
    // Update updates the value of the super smoother given the next sample and panics on infinite input.
    func (s *SuperSmoother) Update(sample float64) float64 {
        result, err := s.TryUpdate(sample)
        if err != nil {
            panic(err)
        }
        return result
    }
    """SuperSmoother parameters."""
    
    from __future__ import annotations
    
    from dataclasses import dataclass
    from typing import Optional
    
    from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
    from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
    from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
    from ...core.component_triple_mnemonic import component_triple_mnemonic
    
    
    @dataclass
    class SuperSmootherParams:
        """Parameters for the SuperSmoother indicator."""
    
        shortest_cycle_period: float = 10.0
        """The shortest cycle period in bars (>= 2.0). Default 10.0."""
    
        bar_component: Optional[BarComponent] = None
        """Bar component used by update_bar(); None defaults to Close and is omitted from the mnemonic."""
    
        quote_component: Optional[QuoteComponent] = None
        """Quote component used by update_quote(); None defaults to Mid and is omitted from the mnemonic."""
    
        trade_component: Optional[TradeComponent] = None
        """Trade component used by update_trade(); None defaults to Price and is omitted from the mnemonic."""
    
    
    Params = SuperSmootherParams
    
    
    def default_params() -> SuperSmootherParams:
        """Return default Ehlers SuperSmoother parameters."""
        return SuperSmootherParams()
    
    
    def format_number(value: float) -> str:
        """Format a float parameter cleanly for mnemonics without '-0'."""
        normalized = 0.0 if value == 0.0 else float(value)
        return f"{normalized:g}"
    
    
    def super_smoother_mnemonic(params: Optional[SuperSmootherParams] = None) -> str:
        """Build the SuperSmoother mnemonic string."""
        source = default_params() if params is None else params
        bar_comp = source.bar_component if source.bar_component is not None else DEFAULT_BAR_COMPONENT
        quote_comp = (
            source.quote_component if source.quote_component is not None else DEFAULT_QUOTE_COMPONENT
        )
        trade_comp = (
            source.trade_component if source.trade_component is not None else DEFAULT_TRADE_COMPONENT
        )
        suffix = component_triple_mnemonic(bar_comp, quote_comp, trade_comp)
        shortest_text = format_number(source.shortest_cycle_period)
        return f"ss({shortest_text}{suffix})"
    """Ehlers' two-pole SuperSmoother indicator."""
    
    from __future__ import annotations
    
    import math
    from typing import Optional
    
    from ...core.build_metadata import OutputText, build_metadata
    from ...core.identifier import Identifier
    from ...core.indicator import Indicator
    from ...core.line_indicator import LineIndicator
    from ...core.metadata import Metadata
    from ...core.output import Output
    from ....entities.bar import Bar
    from ....entities.bar_component import DEFAULT_BAR_COMPONENT, bar_component_value
    from ....entities.quote import Quote
    from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, quote_component_value
    from ....entities.scalar import Scalar
    from ....entities.trade import Trade
    from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, trade_component_value
    from .params import SuperSmootherParams, default_params, super_smoother_mnemonic
    
    
    def _smoother_coefficients(period: float) -> tuple[float, float, float]:
        """Compute SuperSmoother (equation 3-3) coefficients at full binary64 precision."""
        smoother_angle = math.sqrt(2.0) * math.pi / period
        a1 = math.exp(-smoother_angle)
        c2 = 2.0 * a1 * math.cos(smoother_angle)
        c3 = -a1 * a1
        return 1.0 - c2 - c3, c2, c3
    
    
    class SuperSmoother(Indicator):
        """Ehlers' two-pole SuperSmoother low-pass filter with a zero at the two-bar Nyquist period."""
    
        def __init__(self, params: Optional[SuperSmootherParams] = None) -> None:
            source = default_params() if params is None else params
    
            if isinstance(source.shortest_cycle_period, bool) or not isinstance(
                source.shortest_cycle_period, (int, float)
            ):
                raise ValueError("shortest_cycle_period must be finite and at least 2 bars")
            shortest = float(source.shortest_cycle_period)
            if not math.isfinite(shortest) or shortest < 2.0:
                raise ValueError("shortest_cycle_period must be finite and at least 2 bars")
    
            bar_comp = source.bar_component if source.bar_component is not None else DEFAULT_BAR_COMPONENT
            quote_comp = (
                source.quote_component if source.quote_component is not None else DEFAULT_QUOTE_COMPONENT
            )
            trade_comp = (
                source.trade_component if source.trade_component is not None else DEFAULT_TRADE_COMPONENT
            )
    
            bar_func = bar_component_value(bar_comp)
            quote_func = quote_component_value(quote_comp)
            trade_func = trade_component_value(trade_comp)
    
            mnemonic = super_smoother_mnemonic(source)
            description = f"Super Smoother {mnemonic}"
            self._line = LineIndicator(
                mnemonic, description, bar_func, quote_func, trade_func, self.update
            )
    
            self._warmup_bars = 2
            self._c1, self._c2, self._c3 = _smoother_coefficients(shortest)
            self._count = 0
            self._input1 = 0.0
            self._output1 = 0.0
            self._output2 = 0.0
            self._current_value = math.nan
            self.reset()
    
        @staticmethod
        def create(params: Optional[SuperSmootherParams] = None) -> "SuperSmoother":
            """Create a new SuperSmoother from parameters."""
            return SuperSmoother(params)
    
        @staticmethod
        def create_default() -> "SuperSmoother":
            """Create a new SuperSmoother with default parameters."""
            return SuperSmoother()
    
        def reset(self) -> None:
            """Reset all streaming histories and priming state."""
            self._count = 0
            self._input1 = 0.0
            self._output1 = 0.0
            self._output2 = 0.0
            self._current_value = math.nan
    
        def warmup_bars(self) -> int:
            """Return the number of initial NaN outputs before priming."""
            return self._warmup_bars
    
        def value(self) -> float:
            """Return the latest calculated value (NaN before priming)."""
            return self._current_value
    
        def is_primed(self) -> bool:
            """Return whether the indicator has produced at least one primed sample."""
            return self._count > self._warmup_bars
    
        def metadata(self) -> Metadata:
            """Return metadata describing this indicator and its scalar output."""
            return build_metadata(
                Identifier.SUPER_SMOOTHER,
                self._line.mnemonic,
                self._line.description,
                [OutputText(self._line.mnemonic, self._line.description)],
            )
    
        def update(self, sample: float) -> float:
            """Consume one scalar observation and return the current SuperSmoother value."""
            if isinstance(sample, bool) or not isinstance(sample, (int, float)):
                raise ValueError("sample must be finite or NaN")
            numeric = float(sample)
            if math.isnan(numeric):
                return math.nan
            if not math.isfinite(numeric):
                raise ValueError("sample must be finite or NaN")
    
            if self._count == 0:
                self._input1 = numeric
                self._output1 = numeric
                self._output2 = numeric
    
            output = (
                self._c1 * (numeric + self._input1) / 2.0
                + self._c2 * self._output1
                + self._c3 * self._output2
            )
    
            self._input1 = numeric
            self._output2 = self._output1
            self._output1 = output
            self._count += 1
    
            if self._count > self._warmup_bars:
                self._current_value = output
                return output
            return math.nan
    
        def update_scalar(self, sample: Scalar) -> Output:
            return self._line.update_scalar(sample)
    
        def update_bar(self, sample: Bar) -> Output:
            return self._line.update_bar(sample)
    
        def update_quote(self, sample: Quote) -> Output:
            return self._line.update_quote(sample)
    
        def update_trade(self, sample: Trade) -> Output:
            return self._line.update_trade(sample)
    import { BarComponent, DefaultBarComponent } from '../../../entities/bar-component';
    import { DefaultQuoteComponent, QuoteComponent } from '../../../entities/quote-component';
    import { DefaultTradeComponent, TradeComponent } from '../../../entities/trade-component';
    import { componentTripleMnemonic } from '../../core/component-triple-mnemonic';
    
    /** Describes parameters to create an instance of Ehlers' SuperSmoother indicator. */
    export interface SuperSmootherParams {
        /** Shortest cycle period in bars (>= 2). Default: 10. */
        shortestCyclePeriod?: number;
    
        /** Bar component used when updating with a bar sample; undefined defaults to Close. */
        barComponent?: BarComponent;
    
        /** Quote component used when updating with a quote sample; undefined defaults to Mid. */
        quoteComponent?: QuoteComponent;
    
        /** Trade component used when updating with a trade sample; undefined defaults to Price. */
        tradeComponent?: TradeComponent;
    }
    
    export type Params = SuperSmootherParams;
    
    export function defaultParams(): SuperSmootherParams {
        return { shortestCyclePeriod: 10 };
    }
    
    export function formatNumber(value: number): string {
        const normalized = Object.is(value, -0) ? 0 : value;
        return String(normalized);
    }
    
    export function superSmootherMnemonic(params?: SuperSmootherParams): string {
        const shortest = params?.shortestCyclePeriod ?? 10;
        const barComp = params?.barComponent ?? DefaultBarComponent;
        const quoteComp = params?.quoteComponent ?? DefaultQuoteComponent;
        const tradeComp = params?.tradeComponent ?? DefaultTradeComponent;
        const suffix = componentTripleMnemonic(barComp, quoteComp, tradeComp);
        return `ss(${formatNumber(shortest)}${suffix})`;
    }
    ✓ • 0ms

## Activity

    $ tail -52 go/indicators/johnehlers/supersmoother/supersmoother.go; rg -n 'shortest|finite|Finite|NAN|nan|NaN|output[12]|input1|count|angle|warmup|coefficient' {zig/src/indicators/john_ehlers/super_smoother/super_smoother.zig,rs/src/indicators/john_ehlers/super_smoother/super_smoother.rs} | cut -d/ -f6- | head -116; rg -i 'super_?smoother' {ts,go,py,zig/src,rs/src}/indicators/{core,factory} | rg -vi 'adaptive|test|spec' | head -68; ls ../znote/inputs/john-ehlers/{2013-cycle-analytics-for-traders,tasc/2014-01-predictive-and-successful-indicators,prepared-for-conversion/super-smoother}
    
    // Metadata describes the output data of the indicator.
    func (s *SuperSmoother) Metadata() core.Metadata {
        return core.BuildMetadata(
            core.SuperSmoother,
            s.LineIndicator.Mnemonic,
            s.LineIndicator.Description,
            []core.OutputText{
                {Mnemonic: s.LineIndicator.Mnemonic, Description: s.LineIndicator.Description},
            },
        )
    }
    
    // TryUpdate consumes one scalar sample and returns an error if sample is infinite.
    func (s *SuperSmoother) TryUpdate(sample float64) (float64, error) {
        s.mu.Lock()
        defer s.mu.Unlock()
    
        if math.IsNaN(sample) {
            return math.NaN(), nil
        }
        if math.IsInf(sample, 0) {
            return math.NaN(), errors.New("sample must be finite or NaN")
        }
    
        if s.count == 0 {
            s.input1 = sample
            s.output1 = sample
            s.output2 = sample
        }
    
        output := s.c1*(sample+s.input1)/2.0 + s.c2*s.output1 + s.c3*s.output2
        s.input1 = sample
        s.output2 = s.output1
        s.output1 = output
        s.count++
    
        if s.count > s.warmupBars {
            s.currentValue = output
            return output, nil
        }
        return math.NaN(), nil
    }
    
    // Update updates the value of the super smoother given the next sample and panics on infinite input.
    func (s *SuperSmoother) Update(sample float64) float64 {
        result, err := s.TryUpdate(sample)
        if err != nil {
            panic(err)
        }
        return result
    }
    super_smoother.rs:31:    pub shortest_cycle_period: f64,
    super_smoother.rs:42:            shortest_cycle_period: 10.0,
    super_smoother.rs:59:fn smoother_coefficients(period: f64) -> (f64, f64, f64) {
    super_smoother.rs:60:    let smoother_angle = SQRT_2 * PI / period;
    super_smoother.rs:61:    let a1 = (-smoother_angle).exp();
    super_smoother.rs:62:    let c2 = 2.0 * a1 * smoother_angle.cos();
    super_smoother.rs:72:    let shortest_text = format_number(params.shortest_cycle_period);
    super_smoother.rs:73:    format!("ss({shortest_text}{suffix})")
    super_smoother.rs:78:    warmup_count: usize,
    super_smoother.rs:82:    count: usize,
    super_smoother.rs:83:    input1: f64,
    super_smoother.rs:84:    output1: f64,
    super_smoother.rs:85:    output2: f64,
    super_smoother.rs:98:        let shortest = params.shortest_cycle_period;
    super_smoother.rs:99:        if !shortest.is_finite() || shortest < 2.0 {
    super_smoother.rs:101:                "invalid super smoother parameters: shortest_cycle_period must be finite and at least 2 bars"
    super_smoother.rs:114:        let (c1, c2, c3) = smoother_coefficients(shortest);
    super_smoother.rs:129:            warmup_count: 2,
    super_smoother.rs:133:            count: 0,
    super_smoother.rs:134:            input1: 0.0,
    super_smoother.rs:135:            output1: 0.0,
    super_smoother.rs:136:            output2: 0.0,
    super_smoother.rs:137:            current_value: f64::NAN,
    super_smoother.rs:145:        self.count = 0;
    super_smoother.rs:146:        self.input1 = 0.0;
    super_smoother.rs:147:        self.output1 = 0.0;
    super_smoother.rs:148:        self.output2 = 0.0;
    super_smoother.rs:149:        self.current_value = f64::NAN;
    super_smoother.rs:152:    pub fn warmup_bars(&self) -> usize {
    super_smoother.rs:153:        self.warmup_count
    super_smoother.rs:161:        if sample.is_nan() {
    super_smoother.rs:162:            return Ok(f64::NAN);
    super_smoother.rs:164:        if sample.is_infinite() {
    super_smoother.rs:165:            return Err("sample must be finite or NaN".to_string());
    super_smoother.rs:168:        if self.count == 0 {
    super_smoother.rs:169:            self.input1 = sample;
    super_smoother.rs:170:            self.output1 = sample;
    super_smoother.rs:171:            self.output2 = sample;
    super_smoother.rs:175:            self.c1 * (sample + self.input1) / 2.0 + self.c2 * self.output1 + self.c3 * self.output2;
    super_smoother.rs:176:        self.input1 = sample;
    super_smoother.rs:177:        self.output2 = self.output1;
    super_smoother.rs:178:        self.output1 = output;
    super_smoother.rs:179:        self.count += 1;
    super_smoother.rs:181:        if self.count > self.warmup_count {
    super_smoother.rs:185:            Ok(f64::NAN)
    super_smoother.rs:191:            .expect("SuperSmoother::update: sample must be finite or NaN")
    super_smoother.rs:202:        self.count > self.warmup_count
    super_smoother.rs:240:                    shortest_cycle_period: 2.0,
    super_smoother.rs:248:                    shortest_cycle_period: 3.0,
    super_smoother.rs:256:                    shortest_cycle_period: 5.0,
    super_smoother.rs:264:                    shortest_cycle_period: 8.0,
    super_smoother.rs:272:                    shortest_cycle_period: 10.0,
    super_smoother.rs:280:                    shortest_cycle_period: 10.5,
    super_smoother.rs:288:                    shortest_cycle_period: 20.0,
    super_smoother.rs:296:                    shortest_cycle_period: 40.0,
    super_smoother.rs:304:                    shortest_cycle_period: 80.0,
    super_smoother.rs:312:                    shortest_cycle_period: 252.0,
    super_smoother.rs:325:        for (params, expected, expected_warmup) in reference_cases() {
    super_smoother.rs:327:            assert_eq!(filter.warmup_bars(), expected_warmup);
    super_smoother.rs:329:            assert!(filter.value().is_nan());
    super_smoother.rs:335:                if index < expected_warmup {
    super_smoother.rs:337:                    assert!(actual.is_nan());
    super_smoother.rs:338:                    assert!(filter.value().is_nan());
    super_smoother.rs:341:                    assert!(!target.is_nan());
    super_smoother.rs:355:    fn test_nan_skips_state_and_reset_reproduces_start() {
    super_smoother.rs:361:                assert!(first.update(f64::NAN).is_nan());
    super_smoother.rs:365:                if right.is_nan() {
    super_smoother.rs:366:                    assert!(left.is_nan());
    super_smoother.rs:374:            assert!(first.value().is_nan());
    super_smoother.rs:379:                if right.is_nan() {
    super_smoother.rs:380:                    assert!(left.is_nan());
    super_smoother.rs:391:        let mut first_finite: Option<usize> = None;
    super_smoother.rs:392:        let mut last_constant = f64::NAN;
    super_smoother.rs:395:            if first_finite.is_none() && output.is_finite() {
    super_smoother.rs:396:                first_finite = Some(index);
    super_smoother.rs:400:        assert_eq!(first_finite, Some(constant_filter.warmup_bars()));
    super_smoother.rs:404:        let mut last_nyquist = f64::NAN;
    super_smoother.rs:413:    fn test_invalid_parameters_and_infinite_samples() {
    super_smoother.rs:416:                shortest_cycle_period: 1.0,
    super_smoother.rs:420:                shortest_cycle_period: 1.999,
    super_smoother.rs:424:                shortest_cycle_period: 0.0,
    super_smoother.rs:428:                shortest_cycle_period: -2.0,
    super_smoother.rs:432:                shortest_cycle_period: f64::NAN,
    super_smoother.rs:436:                shortest_cycle_period: f64::INFINITY,
    super_smoother.rs:440:                shortest_cycle_period: f64::NEG_INFINITY,
    super_smoother.rs:471:                    shortest_cycle_period: 10.5,
    super_smoother.rs:554:            if ref_scalar.value.is_nan() {
    super_smoother.rs:555:                assert!(bar_scalar.value.is_nan());
    super_smoother.rs:568:        assert!(!quote_out[0].downcast_ref::<Scalar>().unwrap().value.is_nan());
    super_smoother.rs:577:        assert!(!trade_out[0].downcast_ref::<Scalar>().unwrap().value.is_nan());
    super_smoother.rs:584:            r#"{"shortestCyclePeriod": 10.5}"#,
    super_smoother.rs:589:        assert!(create_indicator(Identifier::SuperSmoother, r#"{"shortestCyclePeriod": "bad"}"#).is_err());
    super_smoother.rs:590:        assert!(create_indicator(Identifier::SuperSmoother, r#"{"shortestCyclePeriod": 0}"#).is_err());
    super_smoother.zig:36:    shortest_cycle_period: f64 = 10.0,
    super_smoother.zig:53:    const smoother_angle = math.sqrt2 * math.pi / period;
    super_smoother.zig:54:    const a1 = @exp(-smoother_angle);
    super_smoother.zig:55:    const c2 = 2.0 * a1 * @cos(smoother_angle);
    super_smoother.zig:73:        normalizeZero(params.shortest_cycle_period),
    super_smoother.zig:82:    warmup_count: usize,
    super_smoother.zig:87:    count: usize,
    super_smoother.zig:88:    input1: f64,
    super_smoother.zig:89:    output1: f64,
    super_smoother.zig:90:    output2: f64,
    super_smoother.zig:99:        const shortest = params.shortest_cycle_period;
    super_smoother.zig:100:        if (!math.isFinite(shortest) or shortest < 2.0) {
    super_smoother.zig:104:        const smoother = smootherCoefficients(shortest);
    super_smoother.zig:123:            .warmup_count = 2,
    super_smoother.zig:127:            .count = 0,
    super_smoother.zig:128:            .input1 = 0.0,
    super_smoother.zig:129:            .output1 = 0.0,
    super_smoother.zig:130:            .output2 = 0.0,
    super_smoother.zig:131:            .current_value = math.nan(f64),
    super_smoother.zig:145:        self.count = 0;
    super_smoother.zig:146:        self.input1 = 0.0;
    super_smoother.zig:147:        self.output1 = 0.0;
    super_smoother.zig:148:        self.output2 = 0.0;
    cut: write error: Broken pipe
    zig/src/indicators/core/identifier.zig:    super_smoother = 40,
    zig/src/indicators/core/identifier.zig:            .super_smoother => "superSmoother",
    zig/src/indicators/core/identifier.zig:            .{ "superSmoother", Identifier.super_smoother },
    zig/src/indicators/factory/factory.zig:const ss_mod = @import("../john_ehlers/super_smoother/super_smoother.zig");
    zig/src/indicators/factory/factory.zig:        .super_smoother => blk: {
    zig/src/indicators/factory/factory.zig:            break :blk createWithParams(ss_mod.SuperSmoother, allocator, ss_mod.SuperSmoother.init(.{
    zig/src/indicators/factory/factory.zig:    const smoother_default = try create(allocator, .super_smoother, "{}");
    zig/src/indicators/factory/factory.zig:    const smoother_custom = try create(allocator, .super_smoother,
    zig/src/indicators/factory/factory.zig:        create(allocator, .super_smoother,
    zig/src/indicators/factory/factory.zig:        create(allocator, .super_smoother,
    rs/src/indicators/factory/factory.rs:use crate::indicators::john_ehlers::super_smoother::{SuperSmoother, SuperSmootherParams};
    rs/src/indicators/factory/factory.rs:        Identifier::SuperSmoother => {
    rs/src/indicators/factory/factory.rs:            let mut options = SuperSmootherParams::default();
    rs/src/indicators/factory/factory.rs:            Ok(Box::new(SuperSmoother::new(&options)?))
    rs/src/indicators/factory/factory.rs:            Identifier::SuperSmoother,
    rs/src/indicators/factory/factory.rs:        let smoother_default = create_indicator(Identifier::SuperSmoother, "{}").unwrap();
    zig/src/indicators/core/descriptors.zig:    .{ .identifier = .super_smoother, .family = "John Ehlers", .adaptivity = .static_, .input_requirement = .scalar_input, .volume_usage = .no_volume, .outputs = &[_]OD{.{ .kind = 1, .shape = .scalar, .role = .smoother, .pane = .price }} },
    go/indicators/factory/factory.go:    "zpano/indicators/johnehlers/supersmoother"
    go/indicators/factory/factory.go:    case core.SuperSmoother:
    go/indicators/factory/factory.go:        p := supersmoother.DefaultParams()
    go/indicators/factory/factory.go:        return supersmoother.NewSuperSmoother(p)
    go/indicators/core/descriptors.go:    SuperSmoother: {
    go/indicators/core/descriptors.go:        Identifier: SuperSmoother, Family: "John Ehlers",
    go/indicators/core/identifier.go:    // SuperSmoother identifies the Ehlers Super Smoother (SS) indicator.
    go/indicators/core/identifier.go:    SuperSmoother
    go/indicators/core/identifier.go:    superSmoother                                  = "superSmoother"
    go/indicators/core/identifier.go:    case SuperSmoother:
    go/indicators/core/identifier.go:        return superSmoother
    go/indicators/core/identifier.go:    case superSmoother:
    go/indicators/core/identifier.go:        *i = SuperSmoother
    ts/indicators/factory/factory.ts:import { SuperSmoother } from '../john-ehlers/super-smoother/super-smoother.js';
    ts/indicators/factory/factory.ts:        case IndicatorIdentifier.SuperSmoother:
    ts/indicators/factory/factory.ts:            return new SuperSmoother({ ...defaultSsParams(), ...p });
    py/indicators/factory/factory.py:    if identifier == Identifier.SUPER_SMOOTHER:
    py/indicators/factory/factory.py:        from ..john_ehlers.super_smoother.params import default_params
    py/indicators/factory/factory.py:        from ..john_ehlers.super_smoother.super_smoother import SuperSmoother
    py/indicators/factory/factory.py:        return SuperSmoother.create(_apply(default_params(), params))
    ts/indicators/core/indicator-identifier.ts:    SuperSmoother,
    py/indicators/core/identifier.py:    SUPER_SMOOTHER = 40
    py/indicators/core/identifier.py:    # market structure via half-window box-counting fractal dimension and SuperSmoother.
    py/indicators/core/identifier.py:    # RMS-normalized SuperSmoother oscillator.
    py/indicators/core/identifier.py:    # whitening, SuperSmoother filtering, and peak-envelope AGC normalization.
    py/indicators/core/identifier.py:    # whitening, 50-bar RMS normalization, inverse Fisher soft-limiting, and SuperSmoother filtering.
    py/indicators/core/identifier.py:    # second-order high-pass filter and SuperSmoother normalized by a 100-bar RMS.
    py/indicators/core/identifier.py:    # Identifies Ehlers' Reflex (REFL) indicator, a chord-detrended SuperSmoother
    py/indicators/core/identifier.py:    # Identifies Ehlers' Trendflex (TRFL) indicator, a trend-retaining SuperSmoother
    py/indicators/core/descriptors.py:    Id.SUPER_SMOOTHER: _d(
    py/indicators/core/descriptors.py:        Id.SUPER_SMOOTHER, "John Ehlers", A.STATIC, I.SCALAR_INPUT, V.NO_VOLUME,
    rs/src/indicators/core/identifier.rs:    SuperSmoother = 40,
    rs/src/indicators/core/identifier.rs:    /// market structure via half-window box-counting fractal dimension and SuperSmoother.
    rs/src/indicators/core/identifier.rs:    /// RMS-normalized SuperSmoother oscillator.
    rs/src/indicators/core/identifier.rs:    /// whitening, SuperSmoother filtering, and peak-envelope AGC normalization.
    rs/src/indicators/core/identifier.rs:    /// whitening, 50-bar RMS normalization, inverse Fisher soft-limiting, and SuperSmoother filtering.
    rs/src/indicators/core/identifier.rs:    /// second-order high-pass filter and SuperSmoother normalized by a 100-bar RMS.
    rs/src/indicators/core/identifier.rs:    /// Identifies Ehlers' Reflex (REFL) indicator, a chord-detrended SuperSmoother
    rs/src/indicators/core/identifier.rs:    /// Identifies Ehlers' Trendflex (TRFL) indicator, a trend-retaining SuperSmoother
    rs/src/indicators/core/identifier.rs:            Self::SuperSmoother => "superSmoother",
    rs/src/indicators/core/identifier.rs:            "superSmoother" => Some(Self::SuperSmoother),
    rs/src/indicators/core/descriptors.rs:        identifier: SuperSmoother,
    ts/indicators/core/descriptors.ts:  [IndicatorIdentifier.SuperSmoother, desc(IndicatorIdentifier.SuperSmoother, 'John Ehlers', A.Static, I.ScalarInput, V.NoVolume, [out(0, S.Scalar, R.Smoother, P.Price)])],
    ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders:
    assets
    ch1.md
    ch10.md
    ch11.md
    ch12.md
    ch13.md
    ch14.md
    ch15.md
    ch16.md
    ch17.md
    ch2.md
    ch3.md
    ch4.md
    ch5.md
    ch6.md
    ch7.md
    ch8.md
    ch9.md
    toc.md
    
    ../znote/inputs/john-ehlers/prepared-for-conversion/super-smoother:
    __pycache__
    description.md
    super-smoother.py
    test_super_smoother.py
    test_testdata.py
    testdata.rs
    testdata.ts
    testdata.zig
    testdata_test.go
    
    ../znote/inputs/john-ehlers/tasc/2014-01-predictive-and-successful-indicators:
    assets
    content.md
    implementation-comparison.md
    tips
    ✓ • 0ms

## Activity

    Searched the web for site:wiley.com Ehlers Cycle Analytics for Traders chapter 3 SuperSmoother 2013 smoothing filters

## Activity

    Searched for 'Filt[ 0 ]' in https://traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html

## Assistant

I found a startup difference with AmiBroker. I’ll check how the chart tools handle warmup and frequency normalization.

## Activity

    $ rg -n 'shortest|finite|Finite|nan|NaN|output[12]|input1|count|angle|warmup|coefficient|assert' zig/src/indicators/john_ehlers/super_smoother/super_smoother.zig | head -55; rg -n 'expectedP10\b|92.769635|it\(' ts/indicators/john-ehlers/super-smoother/{testdata,super-smoother.spec}.ts | cut -c 1-190 | head -25; head -63 py/indicators/john_ehlers/super_smoother/super_smoother.py; cat notes/indicators/shared/skills/indicator-description/references/{step-response,frequency-response}.md
    36:    shortest_cycle_period: f64 = 10.0,
    53:    const smoother_angle = math.sqrt2 * math.pi / period;
    54:    const a1 = @exp(-smoother_angle);
    55:    const c2 = 2.0 * a1 * @cos(smoother_angle);
    73:        normalizeZero(params.shortest_cycle_period),
    82:    warmup_count: usize,
    87:    count: usize,
    88:    input1: f64,
    89:    output1: f64,
    90:    output2: f64,
    99:        const shortest = params.shortest_cycle_period;
    100:        if (!math.isFinite(shortest) or shortest < 2.0) {
    104:        const smoother = smootherCoefficients(shortest);
    123:            .warmup_count = 2,
    127:            .count = 0,
    128:            .input1 = 0.0,
    129:            .output1 = 0.0,
    130:            .output2 = 0.0,
    131:            .current_value = math.nan(f64),
    145:        self.count = 0;
    146:        self.input1 = 0.0;
    147:        self.output1 = 0.0;
    148:        self.output2 = 0.0;
    149:        self.current_value = math.nan(f64);
    152:    pub fn warmupBars(self: *const SuperSmoother) usize {
    153:        return self.warmup_count;
    161:        return self.count > self.warmup_count;
    178:            return math.nan(f64);
    184:        if (self.count == 0) {
    185:            self.input1 = sample;
    186:            self.output1 = sample;
    187:            self.output2 = sample;
    190:        const output = self.c1 * (sample + self.input1) / 2.0 + self.c2 * self.output1 + self.c3 * self.output2;
    191:        self.input1 = sample;
    192:        self.output2 = self.output1;
    193:        self.output1 = output;
    194:        self.count += 1;
    196:        if (self.count > self.warmup_count) {
    200:        return math.nan(f64);
    204:        return self.tryUpdate(sample) catch @panic("SuperSmoother.update: sample must be finite or NaN");
    243:    warmup: usize,
    248:        .{ .params = .{ .shortest_cycle_period = 2.0 }, .expected = testdata.expectedP2(), .warmup = 2 },
    249:        .{ .params = .{ .shortest_cycle_period = 3.0 }, .expected = testdata.expectedP3(), .warmup = 2 },
    250:        .{ .params = .{ .shortest_cycle_period = 5.0 }, .expected = testdata.expectedP5(), .warmup = 2 },
    251:        .{ .params = .{ .shortest_cycle_period = 8.0 }, .expected = testdata.expectedP8(), .warmup = 2 },
    252:        .{ .params = .{ .shortest_cycle_period = 10.0 }, .expected = testdata.expectedP10(), .warmup = 2 },
    253:        .{ .params = .{ .shortest_cycle_period = 10.5 }, .expected = testdata.expectedP10_5(), .warmup = 2 },
    254:        .{ .params = .{ .shortest_cycle_period = 20.0 }, .expected = testdata.expectedP20(), .warmup = 2 },
    255:        .{ .params = .{ .shortest_cycle_period = 40.0 }, .expected = testdata.expectedP40(), .warmup = 2 },
    256:        .{ .params = .{ .shortest_cycle_period = 80.0 }, .expected = testdata.expectedP80(), .warmup = 2 },
    257:        .{ .params = .{ .shortest_cycle_period = 252.0 }, .expected = testdata.expectedP252(), .warmup = 2 },
    268:        try testing.expectEqual(item.warmup, filter.warmupBars());
    275:            if (index < item.warmup) {
    290:test "SuperSmoother skips NaN without state mutation and reset reproduces start" {
    301:            try testing.expect(math.isNan(first.update(math.nan(f64))));
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:29:    { params: { shortestCyclePeriod: 10 }, expected: testdata.expectedP10, warmup: 2 },
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:38:    it('matches all ten 252-bar reference configurations', () => {
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:65:    it('skips NaN without mutating state and reset reproduces initial stream', () => {
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:97:    it('preserves constant input and suppresses alternating Nyquist input', () => {
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:115:    it('rejects invalid parameters and infinite samples without mutating state', () => {
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:137:    it('produces expected metadata and mnemonics across component combinations', () => {
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:166:    it('updates entities via default components and instantiates through factory', () => {
    ts/indicators/john-ehlers/super-smoother/testdata.ts:309:export const expectedP10: number[] = [
    ts/indicators/john-ehlers/super-smoother/testdata.ts:310:    NaN, NaN, 92.7696354780799, 93.6167957999287, 94.1729806420393, 94.4091806346233,
    """Ehlers' two-pole SuperSmoother indicator."""
    
    from __future__ import annotations
    
    import math
    from typing import Optional
    
    from ...core.build_metadata import OutputText, build_metadata
    from ...core.identifier import Identifier
    from ...core.indicator import Indicator
    from ...core.line_indicator import LineIndicator
    from ...core.metadata import Metadata
    from ...core.output import Output
    from ....entities.bar import Bar
    from ....entities.bar_component import DEFAULT_BAR_COMPONENT, bar_component_value
    from ....entities.quote import Quote
    from ....entities.quote_component import DEFAULT_QUOTE_COMPONENT, quote_component_value
    from ....entities.scalar import Scalar
    from ....entities.trade import Trade
    from ....entities.trade_component import DEFAULT_TRADE_COMPONENT, trade_component_value
    from .params import SuperSmootherParams, default_params, super_smoother_mnemonic
    
    
    def _smoother_coefficients(period: float) -> tuple[float, float, float]:
        """Compute SuperSmoother (equation 3-3) coefficients at full binary64 precision."""
        smoother_angle = math.sqrt(2.0) * math.pi / period
        a1 = math.exp(-smoother_angle)
        c2 = 2.0 * a1 * math.cos(smoother_angle)
        c3 = -a1 * a1
        return 1.0 - c2 - c3, c2, c3
    
    
    class SuperSmoother(Indicator):
        """Ehlers' two-pole SuperSmoother low-pass filter with a zero at the two-bar Nyquist period."""
    
        def __init__(self, params: Optional[SuperSmootherParams] = None) -> None:
            source = default_params() if params is None else params
    
            if isinstance(source.shortest_cycle_period, bool) or not isinstance(
                source.shortest_cycle_period, (int, float)
            ):
                raise ValueError("shortest_cycle_period must be finite and at least 2 bars")
            shortest = float(source.shortest_cycle_period)
            if not math.isfinite(shortest) or shortest < 2.0:
                raise ValueError("shortest_cycle_period must be finite and at least 2 bars")
    
            bar_comp = source.bar_component if source.bar_component is not None else DEFAULT_BAR_COMPONENT
            quote_comp = (
                source.quote_component if source.quote_component is not None else DEFAULT_QUOTE_COMPONENT
            )
            trade_comp = (
                source.trade_component if source.trade_component is not None else DEFAULT_TRADE_COMPONENT
            )
    
            bar_func = bar_component_value(bar_comp)
            quote_func = quote_component_value(quote_comp)
            trade_func = trade_component_value(trade_comp)
    
            mnemonic = super_smoother_mnemonic(source)
            description = f"Super Smoother {mnemonic}"
            self._line = LineIndicator(
                mnemonic, description, bar_func, quote_func, trade_func, self.update
            )
    # Response to a sustained upward change
    
    The step separates the effect of a single change from the continuing movement of a market. Show the input and outputs, compare settings, and explain the result even when the response is zero, clipped, undefined or identical across settings. Do not call a priming artifact an overshoot.
    
    ## Construct the experiment
    
    1. Start with the [step recipe](../recipes/step-up.json), [settings](../templates/step-response.json) and [generation commands](indicator-study.md). From zero-based index 0 through 127, $x_t=100$; from $t_0=128$ through 383, $x_t=110$. The samples are discrete; connecting segments are not intermediate observations. State levels, index convention, units and entity.
    2. Prime every configuration on the first plateau. Extend both plateaus for slow settings, update `sampleCount` and check actual values before and after the jump. A valid value need not mean a settled internal state. Repeat with longer history when uncertain. Do not reset at the jump. If a constant input prevents a valid output, show the gap and explain the guard. Add a second, explicitly different experiment with a controlled prehistory if useful.
    3. For OHLC, volume or multiple inputs, specify which field changes and which remain fixed. For a pure level shift translate all prices together, preserving range and volume. Inspect the generated fields; construct a deterministic local CSV if the generator cannot hold them fixed. If price is not the quantity measured, also step the relevant input, such as spread or dispersion.
    4. Plot the same settings and colors as in the market study. Show enough prehistory to establish the baseline, mark the first changed sample, and include the tail. Add a close-up or separate pane for small excursions. Measure the arrays, not pixels or the smoothed line between samples.
    
    ## Define and measure the response
    
    Let $b$ be the pre-step output and $c$ the justified limiting output under the new input. State whether $c$ follows from a derivation or is estimated from a stable tail. Do not silently take the final plotted point as the limit. When $c$ exists and differs appreciably from $b$, use directed progress
    
    $$
    r_k=\frac{y_{t_0+k}-b}{c-b},\qquad k=0,1,\ldots
    $$
    
    The first changed input has offset zero. Give the initial output and latency to the first material response, stating the tolerance. For comparable monotone transitions, report the first crossings of 10% and 90% and their difference in samples. Define a settling band, for example $|r_k-1|\leq 0.02$, and find the earliest offset after which all remaining samples stay inside. Report the observation horizon. If the tail is inadequate, say “not established” rather than extrapolating a settling time.
    
    Measure maximum excursion beyond the target as $100\max(0,\max_k r_k-1)$ percent and opposite-direction excursion beyond the starting level as $100\max(0,-\min_k r_k)$ percent. Give peak offsets. Distinguish this latter undershoot from a dip back below the target **after** crossing it: report that dip separately, with reference level and units. A gradual approach from below is not ringing. For a tracking output compare its limit with the intended target in native units; normalization can hide steady-state error.
    
    ## Explain the mechanism
    
    For a settled causal linear time-invariant (LTI) filter with impulse response $h_j$ and input jump $\Delta x$, the change is $\Delta x\sum_{j=0}^{k}h_j$. Positive normalized weights accumulate monotonically. Negative weights can reverse the increments; overshoot requires a partial sum beyond the final gain. For oscillatory modes connect sign changes and decay to the recurrence or poles, not just to the shape of the curve. A damped mechanical analogy must predict the observed reversal or relaxation; a chart cannot establish a physical force in prices.
    
    For a trailing mean of length $N$, $r_k=\min((k+1)/N,1)$. A 20-sample mean first reads 100.5 at index 128 and reaches 110 at index 147. This is 20 new observations but 19 sample intervals after the jump. Use this as a template check, not a prediction for other filters.
    
    When $b=c$, no limit exists, or price units do not apply, do **not** divide by the output change. For a difference or band-pass output measure signed peak, decay and return to baseline. For an oscillator check saturation, persistence and the zero-denominator branch. For bands separate center and width. For an estimator show transient ridges, missing values or fallback periods and how long they persist. A one-time discontinuity is not evidence of a repeating market cycle. If curves coincide, explain the invariance or masking branch and add a discriminating test rather than hiding the result.
    # Frequency response: choose a question before an axis
    
    Use this for a fixed, causal, linear time-invariant scalar filter. A spectrum **of the input** is a different thing from the response **of the instrument**. Do not run a periodogram through `ifres` to explain its heatmap. For a nonlinear, adaptive or bounded transformation use matched sinusoids at several amplitudes, offsets and states in `istudy`. If showing an impulse experiment at all, identify its exact stimulus and initial conditions; do not present it as a general transfer function.
    
    ## Decide which response can be defined
    
    Always include a chart comparing parameter settings, or stimuli for a parameter-free method. For a fixed LTI channel derive the transfer function from its difference equation with zero initial state, identify the relevant passband, zeros and delay, and compare the predicted features with the computed bins. If only a substage is linear, label it separately; its gain does not describe the whole indicator. For a linear multi-input system specify which channel is driven and which are held fixed. Use matched periodic studies when the tool cannot isolate that channel.
    
    Explain at least one feature in terms of the operation. In a trailing mean, equally spaced phases spanning a full cycle sum to zero. Two samples half a cycle apart cancel by opposition; the more general explanation is closure of the vector polygon. A zero in the filter response does not imply that the input lacks that cycle. Connect the same window's slower step response to the longer averaging interval.
    
    ## Empirical alternative for nonlinear or time-varying methods
    
    Use [synthetic data](synthetic-data.md) and `sNN` studies, not `frNN`. Label the result **response to specified periodic inputs**, not an invariant gain or phase curve.
    
    1. Drive the same input component with $x_t=b+A\cos(2\pi t/P+\phi)$, declaring baseline, amplitude, phase and period in samples. Start with periods inside and near the meaningful range. Use identical prehistory across settings, discard documented transients and measure complete cycles. Repeat at another amplitude, offset or prior state to test dependence on the operating point. Hold other inputs fixed or specify their path.
    2. For a scalar output compare range, mean, saturation time, or the fundamental component over $L$ samples spanning whole cycles. For example $C_y=(2/L)\sum_t (y_t-\bar y)e^{-2\pi i t/P}$ for $P>2$. Use the same indices for $C_x$. If meaningful, report $|C_y/C_x|$ with units and $\arg(C_y/C_x)$ as **fundamental** response for that trial only. Check harmonics and drift; omit phase near a vanishing component. Do not fill gaps with zeros or confuse peak-to-peak excursion with fundamental amplitude.
    3. For period or spectrum outputs, compare a known tone with the estimated period or ridge, then use a controlled sweep or simultaneous tones. Report bias, tracking delay, dropout, resolution or range clipping rather than a price gain. Match normalization and color scales. A lagging ridge in a sweep can reflect the finite trailing window, not an error at a stationary frequency.
    4. State what changed with the parameter, what the transformation explains, and which properties the experiment cannot establish. If a step produces saturation while a tone reveals sensitivity, explain the role of sign reversals or state reset.
    
    ## Build the LTI figure
    
    Copy [the settings example](../templates/frequency-response.json) to `assets/fr01.json` and adapt the series, labels and limits. `ifres` accepts `{description, signalLength, indicators, layout}` or a legacy array of entries. Each entry has `identifier`, optional `params`, and optional string `key`. Use distinct, descriptive keys for `lines` and `series`. Omitted keys derive from the mnemonic; repeats get `-2`, `-3`, etc. Only use a supported scalar update and scalar first output. The calculation does not read the market CSV or inherit study settings.
    
    ```sh
    shared=notes/indicators/shared
    assets=notes/indicators/common/simple-moving-average/assets
    (cd go && go build ./cmd/ifres)
    "$shared/make-fres.sh" "$assets" fr01
    ```
    
    For inspection, `go/ifres "$assets/fr01.json" "$scratch/check"` with `scratch=$(mktemp -d)` writes `check-data.json` and `check-layout.json`. Without a prefix the pair is `fres-data.json` and `fres-layout.json`; directory and suffix rules match `istudy`. An omitted layout yields `{}`. `go/ifres --summary "$assets/fr01.json"` prints the legacy preview, not JSON. The wrapper bundles the pair through `make-fres.cjs`; use the [same export and review steps](indicator-study.md) as for market charts.
    
    The data contain `frequencies` and ordered `series`. Each series holds `mnemonic`, `warmup` and six components with `data`, `min`, `max`. The Go JSON keys `amplitudeDecibel`, `amplitudePercent`, `powerDecibel`, `powerPercent`, `phaseDegrees` and `phaseDegreesUnwrapped` differ from the shorter viewer `yMode` names. Gaps are `null`. Min/max are domain hints, sometimes rounded or capped. Inspect **finite samples** over the displayed range, not just the hints. For example:
    
    ```sh
    node -e 'const data=require(process.argv[1]); for (const [key,series] of Object.entries(data.series)) for (const [name,part] of Object.entries(series)) if (part.data) { const values=part.data.filter(Number.isFinite); console.log(key,name,values.length,values.reduce((low,value)=>Math.min(low,value),Infinity),values.reduce((high,value)=>Math.max(high,value),-Infinity)); }' "$scratch/check-data.json"
    ```
    
    ## What the program actually computes
    
    - A probe counts zero updates until primed (limit 10,000). A fresh filter gets that many zeros, then an impulse of 1000 followed by zeros. Default length $N=1024$; choose a power of two at least 4. For long filter tails double $N$ and compare. The computed transform is finite, not an analytic proof of stability.
    - The viewer receives $M=N/2-1$ samples indexed $k=1,\ldots,M$, labeled $f_k=k/M$. By **display convention**, 1 is Nyquist and $P=2/f$ samples; period runs in the opposite direction to frequency. DC is absent. The actual FFT bins are $k/N$ cycles/sample, so the exact bin period is $N/k$. The plotted endpoint is not an independently measured Nyquist bin. Use actual bins for quantitative checks; explain the small grid difference when it matters.
    - For $H(e^{i\omega})=\sum_k h_k e^{-i\omega k}$, amplitude is $|H|$ and power is $|H|^2$. The tool references each to its **first bin**, falling back to the maximum for a zero reference. Percent is 100 times the ratio, capped at 200. The dB code applies $20\log_{10}$ to **both** ratios, clipping to $[-100,10]$ dB. Thus `powerDb` doubles the conventional $10\log_{10}$ power ratio before clipping. Prefer `amplitudeDb` for standard dB comparisons and `powerPct` for relative power. A first-bin reference can obscure a high-pass or band-pass peak. If clipped data hide the answer, don't fix it by widening the axis; use a controlled sinusoid test or a separately derived, clearly labeled plot.
    - `phaseDeg` wraps at ±180°. The implementation's `phaseDegUnwrapped` uses a 179° jump threshold and an accumulated jump correction. Inspect it against wrapped phase and known delay; don't assume a textbook unwrap. Ignore phase near zeros and numerical noise. At nonzero angular frequency phase delay is $-\phi/\omega$ and group delay is $-d\phi/d\omega$ with phase in radians, continuous on the band of interest. Neither equals “bars late everywhere” by default.
    
    ## Layout decisions
    
    | Question | Starting view | Check |
    |---|---|---|
    | How much of a swing survives? | `xMode: period`, `xScale: log`, `yMode: amplitudePct` | 100% is the reference, not a guarantee of unity gain. Include peaks above it. |
    | Where does rejection start? | `amplitudeDb`, log period or linear `frequency` | A conventional half-power point is about −3.01 amplitude dB **relative to the intended passband**. Verify the reference first. |
    | What fraction of power remains? | `powerPct`, linear y | 50% power corresponds to about 70.71% amplitude. Don't read it as a halving of amplitude. |
    | Does delay vary? | `phaseDeg` for wrapping, `phaseDegUnwrapped` for continuous regions | Pair with amplitude, zoom the useful passband, check a known phase analytically. |
    
    `layout.charts` is an array of subplots; the root also supplies defaults. Start with one column, aligned x ranges and the same series colors. Set `columns`, `height`, `gap`, `legend` (`shared` or `perChart`), `margin` and `grid` as needed. Select `series` by key, or use `lines` with `series`, `color`, `width`, `dash`, `mnemonic`. Use `interpolation: linear` around sharp notches. Prefer `minPeriod/maxPeriod`, `minFrequency/maxFrequency`, `minDb/maxDb`, `minPct/maxPct`, `minDeg/maxDeg`; generic `xMin/xMax/yMin/yMax` override them. Log x requires strictly positive bounds. `horizontals` and `verticals` can extend the domain. Keep labels and units visible.
    
    Check the union of all plotted ranges, then choose explicit limits with headroom. Separate curves if one compresses the others. If a useful close-up omits deep notches, disclose the clipping or add an overview. For an SMA sanity check, the first theoretical null is at period $N_{\rm window}$ and the main-lobe delay is $(N_{\rm window}-1)/2$ samples; a discrete grid need not hit that exact zero.
    ✓ • 0ms

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/references/step-response.md; head -45 notes/indicators/shared/skills/indicator-description/references/indicator-study.md; base=../znote/inputs/john-ehlers; head -28 "$base"/2013-cycle-analytics-for-traders/toc.md; rg -n -i 'supersmoother|3-3' "$base"/2013-cycle-analytics-for-traders/ch3.md | cut -c1-125 | head -16; head -20 "$base"/tasc/2014-01-predictive-and-successful-indicators/content.md; rg -n 'Filt\[|Filt =|SuperSmoother' "$base"/tasc/2014-01-predictive-and-successful-indicators/tips/tips.md | head -22; head -5 ts/indicators/john-ehlers/super-smoother/testdata.ts; ls -lh notes/indicators/shared/data/ant.csv; head -1 notes/indicators/shared/data/ant.csv; tail -1 notes/indicators/shared/data/ant.csv
    # Response to a sustained upward change
    
    The step separates the effect of a single change from the continuing movement of a market. Show the input and outputs, compare settings, and explain the result even when the response is zero, clipped, undefined or identical across settings. Do not call a priming artifact an overshoot.
    
    ## Construct the experiment
    
    1. Start with the [step recipe](../recipes/step-up.json), [settings](../templates/step-response.json) and [generation commands](indicator-study.md). From zero-based index 0 through 127, $x_t=100$; from $t_0=128$ through 383, $x_t=110$. The samples are discrete; connecting segments are not intermediate observations. State levels, index convention, units and entity.
    2. Prime every configuration on the first plateau. Extend both plateaus for slow settings, update `sampleCount` and check actual values before and after the jump. A valid value need not mean a settled internal state. Repeat with longer history when uncertain. Do not reset at the jump. If a constant input prevents a valid output, show the gap and explain the guard. Add a second, explicitly different experiment with a controlled prehistory if useful.
    3. For OHLC, volume or multiple inputs, specify which field changes and which remain fixed. For a pure level shift translate all prices together, preserving range and volume. Inspect the generated fields; construct a deterministic local CSV if the generator cannot hold them fixed. If price is not the quantity measured, also step the relevant input, such as spread or dispersion.
    4. Plot the same settings and colors as in the market study. Show enough prehistory to establish the baseline, mark the first changed sample, and include the tail. Add a close-up or separate pane for small excursions. Measure the arrays, not pixels or the smoothed line between samples.
    
    ## Define and measure the response
    
    Let $b$ be the pre-step output and $c$ the justified limiting output under the new input. State whether $c$ follows from a derivation or is estimated from a stable tail. Do not silently take the final plotted point as the limit. When $c$ exists and differs appreciably from $b$, use directed progress
    
    $$
    r_k=\frac{y_{t_0+k}-b}{c-b},\qquad k=0,1,\ldots
    $$
    
    The first changed input has offset zero. Give the initial output and latency to the first material response, stating the tolerance. For comparable monotone transitions, report the first crossings of 10% and 90% and their difference in samples. Define a settling band, for example $|r_k-1|\leq 0.02$, and find the earliest offset after which all remaining samples stay inside. Report the observation horizon. If the tail is inadequate, say “not established” rather than extrapolating a settling time.
    
    Measure maximum excursion beyond the target as $100\max(0,\max_k r_k-1)$ percent and opposite-direction excursion beyond the starting level as $100\max(0,-\min_k r_k)$ percent. Give peak offsets. Distinguish this latter undershoot from a dip back below the target **after** crossing it: report that dip separately, with reference level and units. A gradual approach from below is not ringing. For a tracking output compare its limit with the intended target in native units; normalization can hide steady-state error.
    
    ## Explain the mechanism
    
    For a settled causal linear time-invariant (LTI) filter with impulse response $h_j$ and input jump $\Delta x$, the change is $\Delta x\sum_{j=0}^{k}h_j$. Positive normalized weights accumulate monotonically. Negative weights can reverse the increments; overshoot requires a partial sum beyond the final gain. For oscillatory modes connect sign changes and decay to the recurrence or poles, not just to the shape of the curve. A damped mechanical analogy must predict the observed reversal or relaxation; a chart cannot establish a physical force in prices.
    
    For a trailing mean of length $N$, $r_k=\min((k+1)/N,1)$. A 20-sample mean first reads 100.5 at index 128 and reaches 110 at index 147. This is 20 new observations but 19 sample intervals after the jump. Use this as a template check, not a prediction for other filters.
    
    When $b=c$, no limit exists, or price units do not apply, do **not** divide by the output change. For a difference or band-pass output measure signed peak, decay and return to baseline. For an oscillator check saturation, persistence and the zero-denominator branch. For bands separate center and width. For an estimator show transient ridges, missing values or fallback periods and how long they persist. A one-time discontinuity is not evidence of a repeating market cycle. If curves coincide, explain the invariance or masking branch and add a discriminating test rather than hiding the result.
    # Market studies, runners and SVG export
    
    All commands here start at the repository root. `shared` is `notes/indicators/shared`. Use its adjusted tools, not upstream viewers. The HTML bundlers embed the local D3 libraries and data; opening a finished file needs no web server. The three languages with build scripts are alternatives for the calculation, not three passes over each figure.
    
    ## Set up
    
    ```sh
    shared=notes/indicators/shared
    skill=$shared/skills/indicator-description
    assets=notes/indicators/common/simple-moving-average/assets
    mkdir -p "$assets"
    (cd go && go build ./cmd/istudy && go build ./cmd/ifres)
    ```
    
    Replace the example destination first. For a different folder depth, adjust the runner's `../../../shared` relative to `assets/` and the market settings' `include` relative to the JSON file. Alternatively export `INDICATOR_SHARED` pointing to the absolute shared directory for the runner; this does **not** change JSON path resolution. Do not store machine-specific paths. For a new directory use the following, omitting `fr01` for methods requiring empirical frequency studies. Copy only missing files and preserve tuned settings or runners:
    
    ```sh
    cp -n "$skill/templates/run.sh" "$assets/run.sh"
    cp -n "$skill/templates/study.json" "$assets/s01.json"
    cp -n "$skill/templates/step-response.json" "$assets/s02.json"
    cp -n "$skill/recipes/step-up.json" "$assets/step-up.json"
    node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"
    cp -n "$skill/templates/frequency-response.json" "$assets/fr01.json"
    ```
    
    These templates illustrate a simple moving average, not universal defaults. Edit the copies to match the approved study. If the step recipe changes, regenerate the CSV, update the labels and check the transition. For other inputs follow [synthetic data](synthetic-data.md). The runner rebuilds charts from the saved CSVs, not the recipes. For all three compiled binaries run `bash "$shared/build-istudy.sh"` and, if needed, `bash "$shared/build-ifres.sh"`. They require Go, Rust/Cargo and Zig. The wrappers default to Go. Set `ISTUDY` or `IFRES` to an absolute executable path to select another build such as `rs/target/release/istudy` or `zig/zig-out/bin/ifres`. Node is needed to bundle the HTML.
    
    ## Write the input, not the generated layout
    
    The [working study template](../templates/study.json) compares three SMAs. A study object has `description`, optional `include`, `data`, optional `layout` and `indicators`. `data` and `indicators` are required after inheritance. Each file may include one parent, relative to itself. Nested objects merge, arrays are replaced by the nearer layer. No cycles. A relative CSV path is resolved first from the file supplying `data.file`, then the process working directory. Keep the former unambiguous.
    
    - Default include: `../../../shared/data/ant-settings.json` from an entry's `assets/`. This fixture describes ANT one-minute closing prices and volumes as `trade` records, including global and US sessions. The shared settings emit the last 2048 records with prior warmup, select 09:15–16:15 on 2026-12-11 in local clock time and mark session boundaries. Distinguish the visible selection from the full data window. Don't assume uninterrupted minutes or quote provenance beyond the fixture. Use `%H:%M` ticks for one day, a date plus time across days.
    - `data` accepts `file`, `type`, `delimiter` (usually `;`), `hasHeader`, `key`, `mnemonic`, `description`, `dataTimeZone`, `from`, `to`, `last`, `warmup`. `last` follows the date filters. `warmup: true` feeds earlier rows without emitting them. `layout.selection` only chooses the visible interval. `local` preserves clock labels; specify `UTC`, an offset or an IANA zone deliberately when needed. Never silently reinterpret exchange-local times as UTC instants.
    - CSV rows: `trade` = `time;price[;volume]`; `ohlcv`/`bar` = `time;open;high;low;close[;volume]`; `scalar` = `time;value`; `quote` = `time;askPrice;bidPrice[;askSize;bidSize]` (ask first). Use ordered timestamps, dot decimals, `YYYY-MM-DD` or `YYYY-MM-DD HH:MM:SS` as appropriate. Blank and `#`/`//` comment lines are ignored. For candles use actual OHLCV and an appropriate bar view. Do not inherit ANT selections or session annotations for unrelated data.
    - Each entry needs the factory `identifier`, optional `params` object, optional stable `key`, `pane` (`price`, `own`, `none`), `horizontals` and `outputs`. Use settings names from the factory, not constructor internals. Choose a compatible entity and component. Omit explicit component settings when the default is intended.
    - `outputs` maps zero-based **string** indexes to overrides. Check the metadata order before selecting. `enabled`, `key`, `mnemonic`, `pane`, `group`, `color`, `width`, `dash`, `interpolation`, `renderAs` (`line`/`lineArea` for scalars), `baseline`, `gradient`, `invertGradient` and `horizontals` control presentation. Put like units in the same `group` and different units in separate panes. For heatmap plus period, check the period axis really matches the scalar. Example:
    
    ```json
    {
      "identifier": "autoCorrelationPeriodogram",
      "params": { "source": "article", "minPeriod": 8, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
      "outputs": {
        "0": { "group": "period", "gradient": ["#100b21", "#543387", "#db4771", "#ffc857"] },
        "1": { "group": "period", "color": "#ffffff", "width": 1, "interpolation": "linear" }
      }
    # Cycle Analytics for Traders: Advanced Technical Trading Concepts
    
    ![Cover](assets/cover.png)
    
    **Author:** John F. Ehlers
    
    **Year:** 2013
    
    ## BibTeX
    
    ```bibtex
    @Book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
    }
    ```
    
    ## Chapters
    
    1. [Unified Filter Theory](ch1.md)
    2. [SMAs, EMAs, or Other?](ch2.md)
    3. [Smoothing Filters on Steroids](ch3.md)
    4. [Decyclers](ch4.md)
    5. [Band-Pass Filters](ch5.md)
    64:## SuperSmoother
    108:Having obtained good filtering with minimum delay and minimum delay distortion, it is relatively easy to obtain a zero in
    119:(3-3)
    125:The frequency response of the SuperSmoother filter where the critical period is set to $10$ is shown in Figure 3.10.
    127:![Figure 3.10: Frequency Response of a SuperSmoother Filter Where](assets/ch3_fig_3_10.png)
    129:**Figure 3.10** *Frequency Response of a SuperSmoother Filter Where Period = 10*
    131:## SuperSmoother Filter Applications
    133:A SuperSmoother filter is used anytime a moving average of any type would otherwise be used, with the result that the Sup
    140:2. A smoothing filter should have sufficient selectivity to reduce aliasing noise below the systemic noise level. Since a
    142:I urge readers to universally adapt the SuperSmoother filter set to a cutoff period of $10$ bars or so on all data to att
    150:5. Probably the best filter for most smoothing applications is a two-pole SuperSmoother.
    151:6. A SuperSmoother filter is recommended for universal use to remove aliasing noise.
    # Predictive And Successful Indicators
    
    - **Author:** John F. Ehlers, PhD
    - **Publication:** Technical Analysis of STOCKS & COMMODITIES, Volume 32, January 2014, pp. 16--25
    - **Article URL:** [Article PDF](https://technical.traders.com/archive/article.asp?file=\V32\C01\692EHLE.pdf)
    - **Traders' Tips URL:** [Traders' Tips, January 2014](https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html)
    
    ---
    
    Have you ever thought about how the high-to-low price swings increase as the time interval increases on a chart? This tends to create more noise and distorts indicators. Here are a couple of filters you can incorporate into your trading system to smooth data and remove indicator distortions.
    
    ---
    
    Indicators are typically constructed from filters of one kind or another. Since the price data basically constitutes a stochastic process, and since the filters can only use historical data and have no insight into future data, there is no such thing as a truly predictive indicator. Predictions are usually made by other techniques such as extrapolating a trendline, cross-correlations such as volume leads price, or in context with another filter such as a divergence. All of these techniques are anecdotal.
    
    In this article, I will show you how to carefully craft novel filters to conquer the vagaries of market data, and how to combine them into advanced indicators. Then I will demonstrate how even advanced indicators fail if they are used in the conventional way. Then, using measured probability density functions, I will show how to make the indicators predictive with a high probability of success.
    
    ## Noise
    
    Market data is noisy. The systemic noise arises from hundreds, if not thousands, of traders placing trades nearly simultaneously that each trader, for a variety of reasons, thinks will result in profits. In addition, market data is sampled data rather than continuous data; that is, there is only one data point on the close of each day when using daily data. Even if you average in the high & low prices, there still is only one sample per day. Of course, you can change the sample rate using intraday data, but you are still using sampled data. The result of using sampled data is that there is substantial aliasing noise several octaves below the Nyquist frequency. If you prefer, you can think of this other kind of noise as autocorrelation noise. For daily data, the period of the Nyquist frequency is a two-bar cycle. One octave lower is a four-bar cycle, and one more octave lower is an eight-bar cycle. Aliasing noise swamps the signal for these shorter cycle periods, and the only thing that can be done is to not even try to use cycle periods where the aliasing noise swamps the signal amplitude.
    44:_Ehlers_SuperSmoother Filter (Indicator)
    59:Filt = c1 * ( Close + Close[1] )
    60:    / 2 + c2 * Filt[1] + c3 * Filt[2] ;
    91:Filt = c1 *( HP + HP[1] ) / 2
    92:    + c2 * Filt[1] + c3 * Filt[2] ;
    134:Filt = c1 *( HP + HP[1] ) / 2
    135:    + c2 * Filt[1] + c3 * Filt[2] ;
    142:    if Filt[count] > HighestC then
    143:        HighestC = Filt[count] ;
    144:    if Filt[count] < LowestC then
    145:        LowestC = Filt[count] ;
    193:Filt = c1 *( HP + HP[1] ) / 2
    194:    + c2 * Filt[1] + c3 * Filt[2] ;
    201:    if Filt[count] > HighestC then
    202:        HighestC = Filt[count] ;
    203:    if Filt[count] < LowestC then
    204:        LowestC = Filt[count] ;
    222:  MESA_Stochastic_Indicator.efs, Roofing_Filter.efs, and SuperSmoother_Filter.efs,
    246:SuperSmoother_Filter.efs
    321:var xFilt = null;
    336:        xFilt = efsInternal("Calc_FiltSeries", xHP);
    415:    var nFilt = xFilt.getValue(0);
    export const testInput: number[] = [
        91.500000, 94.815000, 94.375000, 95.095000, 93.780000, 94.625000, 92.530000, 92.750000, 90.315000, 92.470000,
        96.125000, 97.250000, 98.500000, 89.875000, 91.000000, 92.815000, 89.155000, 89.345000, 91.625000, 89.875000,
        88.375000, 87.625000, 84.780000, 83.000000, 83.500000, 81.375000, 84.440000, 89.250000, 86.375000, 86.250000,
        85.250000, 87.125000, 85.815000, 88.970000, 88.470000, 86.875000, 86.815000, 84.875000, 84.190000, 83.875000,
    -rw-r--r-- 1 dev dev 532K Dec 12 13:29 notes/indicators/shared/data/ant.csv
    2026-11-24 04:00;85.11;81518.42554499999
    2026-12-11 19:59;121.3093;2900.893002
    ✓ • 0ms

## Activity

    Searched the web for "Cycle Analytics for Traders" Ehlers "Smoothing Filters" Wiley 2013 John F Wiley chapter 3 doi site:onlinelibrary.wiley.com OR site:wiley.com OR site:books.google.com

## Activity

    Searched the web for site:traders.com "Predictive And Successful Indicators" January 2014 "SuperSmoother" traders tips AmiBroker

## Activity

    Searched for 'function SuperSmoother' in https://traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html

## Reasoning

I have time, but I shouldn't overthink this. I need to decide on my writing plan: should I track a file or just write directly to notes for the article? I’ll focus on providing actual output instead of detailing a plan. Let's check my git status and predict changes.

## Activity

    $ python3 -B -c 'import math
        for period in (5,10,20):
            beta=math.sqrt(2)*math.pi/period
            radius=math.exp(-beta)
            second=2*radius*math.cos(beta)
            third=-radius**2
            first=1-second-third
            print(period, 100+5*first, .5+(second+2*third)/first)
            if period==10:
                hidden=91.5+first*(94.815-91.5)/2
                for prior in (hidden,94.815):print(first*(94.375+94.815)/2+second*prior+third*91.5)' ; head -23 notes/indicators/shared/skills/indicator-description/references/indicator-study.md; rg -n 'SuperSmoother|Super Smoother' ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ -g '*.md' | head -7 | cut -c1-180; rg -n 'shortest|isfinite' py/indicators/john_ehlers/super_smoother/super_smoother.py; git status --short -- notes/indicators/john-ehlers/super-smoother readme/indicators/john-ehlers/super-smoother
    5 103.25265005646693 0.777237131342941
    10 101.26597400805905 1.825321431598317
    92.76963547807989
    96.12256006892818
    20 100.39518159550848 4.038666363882958
    # Market studies, runners and SVG export
    
    All commands here start at the repository root. `shared` is `notes/indicators/shared`. Use its adjusted tools, not upstream viewers. The HTML bundlers embed the local D3 libraries and data; opening a finished file needs no web server. The three languages with build scripts are alternatives for the calculation, not three passes over each figure.
    
    ## Set up
    
    ```sh
    shared=notes/indicators/shared
    skill=$shared/skills/indicator-description
    assets=notes/indicators/common/simple-moving-average/assets
    mkdir -p "$assets"
    (cd go && go build ./cmd/istudy && go build ./cmd/ifres)
    ```
    
    Replace the example destination first. For a different folder depth, adjust the runner's `../../../shared` relative to `assets/` and the market settings' `include` relative to the JSON file. Alternatively export `INDICATOR_SHARED` pointing to the absolute shared directory for the runner; this does **not** change JSON path resolution. Do not store machine-specific paths. For a new directory use the following, omitting `fr01` for methods requiring empirical frequency studies. Copy only missing files and preserve tuned settings or runners:
    
    ```sh
    cp -n "$skill/templates/run.sh" "$assets/run.sh"
    cp -n "$skill/templates/study.json" "$assets/s01.json"
    cp -n "$skill/templates/step-response.json" "$assets/s02.json"
    cp -n "$skill/recipes/step-up.json" "$assets/step-up.json"
    node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"
    cp -n "$skill/templates/frequency-response.json" "$assets/fr01.json"
    ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ch13.md:1:# Chapter 13: Super Smoothers
    ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ch13.md:420:There is a polynomial in the numerator as well as the denominator. The significance of the p
    ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ch13.md:422:The transfer response of the two-pole Super Smoother is shown in Figure 13.10. Note that it
    ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ch13.md:424:The order of Super Smoother filters can be increased indefinitely to increase the sharpness
    ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ch13.md:426:Table 13.4 lists the coefficients of three-pole Super Smoother filters as a function of thei
    ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ch13.md:428:Figure 13.13 shows that a three-pole Super Smoother filter has far more attenuation in the r
    ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ch13.md:432:  Two Pole Super Smoother
    39:        if isinstance(source.shortest_cycle_period, bool) or not isinstance(
    40:            source.shortest_cycle_period, (int, float)
    42:            raise ValueError("shortest_cycle_period must be finite and at least 2 bars")
    43:        shortest = float(source.shortest_cycle_period)
    44:        if not math.isfinite(shortest) or shortest < 2.0:
    45:            raise ValueError("shortest_cycle_period must be finite and at least 2 bars")
    66:        self._c1, self._c2, self._c3 = _smoother_coefficients(shortest)
    120:        if not math.isfinite(numeric):
    ✓ • 0ms

## Activity

    $ sed -n '430,460p' ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/ch13.md; head -21 ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/toc.md; rg -n 'function SuperSmoother|Filt\[ 0 \]|Filt\[0\]|filt\[ 0 \]|filt\[0\]' ../znote/inputs/john-ehlers/tasc/2014-01-predictive-and-successful-indicators/tips/tips.md | head -13; rg -n 'wrapper|SVG|export|assets/run.sh' notes/indicators/shared/skills/indicator-description/references/indicator-study.md | tail -8
    ```easylanguage
    {*********************************************************
      Two Pole Super Smoother
    *********************************************************}
    Inputs: Price((H+L)/2),
            Period(15);
    
    Vars:   a1(0),
            b1(0),
            coef1(0),
            coef2(0),
            coef3(0),
            Filt2(0);
    
    a1 = expvalue(-1.414*3.14159 / Period);
    b1 = 2*a1*Cosine(1.414*180 / Period);
    coef2 = b1;
    coef3 = -a1*a1;
    coef1 = 1 - coef2 - coef3;
    
    Filt2 = coef1*Price + coef2*Filt2[1] + coef3*Filt2[2];
    
    If CurrentBar < 3 then Filt2 = Price;
    
    Plot1(Filt2, "Filt2");
    ```
    
    **Figure 13.8** *EasyLanguage Code to Compute the Two-Pole Super Smoother Filter*
    
    ```javascript
    /***********************************************************
    # Cycle Analytics for Traders: Advanced Technical Trading Concepts
    
    ![Cover](assets/cover.png)
    
    **Author:** John F. Ehlers
    
    **Year:** 2013
    
    ## BibTeX
    
    ```bibtex
    @Book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      publisher = {Wiley},
      year      = {2013},
      series    = {Wiley Trading},
      isbn      = {9781118728604},
    }
    ```
    
    961:function SuperSmoother( array, periods )
    26:These templates illustrate a simple moving average, not universal defaults. Edit the copies to match the approved study. If the step recipe changes, regenerate the CSV, update the labels and check the transition. For other inputs follow [synthetic data](synthetic-data.md). The runner rebuilds charts from the saved CSVs, not the recipes. For all three compiled binaries run `bash "$shared/build-istudy.sh"` and, if needed, `bash "$shared/build-ifres.sh"`. They require Go, Rust/Cargo and Zig. The wrappers default to Go. Set `ISTUDY` or `IFRES` to an absolute executable path to select another build such as `rs/target/release/istudy` or `zig/zig-out/bin/ifres`. Node is needed to bundle the HTML.
    54:bash "$assets/run.sh"
    58:The first command builds all numbered settings in the new template, the second only one. Older runners may require `(cd "$assets" && bash run.sh)` and may list each chart explicitly. Extend them without losing existing figures. The wrapper runs `istudy <settings.json> [output-prefix-or-dir]` then `node make-study.cjs data.json layout.json output.html`, cleaning only its temporary pair. For measurement or debugging keep the pair outside the checkout:
    72:Use the [export helper](../scripts/export-svg.cjs) with a Node-resolvable Playwright package and its Chromium build. If absent and installation is authorized, isolate dependencies outside the checkout:
    78:export NODE_PATH="$tools/node_modules${NODE_PATH:+:$NODE_PATH}"
    79:node "$skill/scripts/export-svg.cjs" "$assets/s01.html" "$assets/fr01.html"
    82:Pass only existing files. Alternatively `bash "$assets/run.sh" --svg` on the new runner builds and exports all charts. The helper opens trusted local files at 1440 × 1100, device scale 1, UTC browser, en-US, dark theme, and uses **Save SVG**. It does not turn the chart into a screenshot. It replaces the same-stem SVG after basic validation. Local clock-time data still use their given labels. Verify time-zone-sensitive charts explicitly.
    84:Manual fallback: open the generated HTML, choose **Dark**, restore the intended selection and layout, wait for rendering, click **Save SVG**, and rename the timestamped download to the exact HTML stem in `assets/`. Reproduce any manual zoom or layout edits in settings and re-export. Open the SVG separately on a light page too. Check missing layers, labels, color contrast, seams, repeated dates, hidden clipping and any interactive guides accidentally left behind. Automation is not a visual review.
    ✓ • 0ms

## Activity

    Searched the web for site:wiley.com Ehlers 2004 Cybernetic Analysis for Stocks and Futures Super Smoothers chapter 13

## Activity

    Searched the web for site:wiley.com Ehlers "Cycle Analytics for Traders" 2013 smoothing filters

## Activity

    Searched the web for site:traders.com 2014 January 'predictive and successful indicators' Ehlers traders tips

## Activity

    $ sed -n '961,983p' ../znote/inputs/john-ehlers/tasc/2014-01-predictive-and-successful-indicators/tips/tips.md; ps -eo pid,ppid,etime,comm | tail -25; head -8 ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/toc.md; rg -n '3-3|\(.*Input.*1.*\)' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch3.md | tail -4
    function SuperSmoother( array, periods )
    {
        a1 = exp( -SQ2 * PI / periods );
        b1 = 2 * a1 * cos( SQ2 * PI / periods );
        c2 = b1;
        c3 = -a1 * a1;
        c1 = 1 - c2 - c3;
    
        Filt = Nz( array );
    
        for ( i = 2; i < BarCount; i++ )
        {
             Filt[ i ] = c1 * ( array[ i ] + array[ i - 1 ] ) / 2 +
                         c2 * Filt[ i - 1 ] +
                         c3 * Filt[ i - 2];
        }
    
        return Filt;
    }
    
    function HighpassFilter( array, periods )
    {
        alpha1 = ( cos( SQ2 * PI / periods ) + sin ( SQ2 * PI / periods ) - 1 ) /  cos( SQ2 * PI / periods );
        PID    PPID     ELAPSED COMMAND
          1       0       00:00 codex
          2       1       00:00 bash
          4       2       00:00 ps
          5       2       00:00 tail
    # Cybernetic Analysis for Stocks and Futures: Cutting-Edge DSP Technology to Improve Your Trading
    
    ![Cover](assets/cover.jpg)
    
    **Author:** John F. Ehlers
    
    **Year:** 2004
    
    116:\text{Output} &= c_1 \cdot (\text{Input} + \text{Input}[1]) / 2 + c_2 \cdot \text{Output}[1] + c_3 \cdot \text{Output}[2]
    119:(3-3)
    ✓ • 0ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html

## Activity

    Searched the web for site:traders.com "Predictive And Successful Indicators" January 2014 Ehlers Traders' Tips

## Activity

    Searched the web for site:wiley.com Ehlers Cybernetic Analysis for Stocks and Futures 2004 "Super Smoothers" Chapter 13

## Assistant

# Proposed entry: Ehlers’ Super Smoother (SS)

**Destination:** `notes/indicators/john-ehlers/super-smoother/`  
**Source:** `readme/indicators/john-ehlers/super-smoother/description.md`  
**Identifier:** `superSmoother`

The destination does not yet exist. I reviewed the supplied description, the five language implementations, their reference fixtures, the original research material available locally, and the indicator-description skill.

The proposed entry covers the **two-pole SuperSmoother with a two-sample input average**, not its earlier, three-pole or adaptive variants.

## 1. Coverage and structure

### Definition

Introduce the Super Smoother as a causal, recursive low-pass filter that estimates the underlying level of a sampled series while attenuating short-period fluctuations.

Explain that its output:

- Retains the physical units of its input.
- Incorporates the current observation without using future observations.
- Has frequency-dependent delay.
- Can temporarily overshoot the input.
- Estimates a smoothed level rather than predicting future prices.

### History and development

Trace the evolution of the filter through three principal publications.

| Publication | Contribution |
|---|---|
| Ehlers (2004), *Cybernetic Analysis for Stocks and Futures*, Chapter 13, Figure 13.8 | Earlier two-pole Super Smoother without the two-sample input average. |
| Ehlers (2013), *Cycle Analytics for Traders*, Chapter 3, Equation 3-3 | The revised SuperSmoother with a zero at the Nyquist frequency. |
| Ehlers (2014), *Predictive and Successful Indicators* | Practical motivation, comparison with conventional smoothing, and the ten-bar example. |

The distinction between the 2004 and 2013 versions deserves explicit treatment. They share a name and recursive denominator but have materially different high-frequency behavior.

Use the January 2014 *Traders’ Tips* implementations to illustrate differences in initialization and platform conventions.

### Purpose and trading applications

Organize the discussion around four practical questions:

- How much of a short-term price fluctuation survives smoothing?
- How quickly does the smoothed level follow a sustained price change?
- What happens near a reversal?
- What information is lost when another indicator receives smoothed rather than raw prices?

Use the market study to identify both a useful reading and a potentially misleading one. In particular, investigate whether a rising filter output can coincide with falling prices.

Avoid interpreting crossings, slope changes or apparent turning points as inherently profitable trading signals.

### Intuition

Develop the physical analogy from Ehlers’ inductors and capacitors into a damped second-order system.

Connect:

- Stored energy to recursive memory.
- Damping to the decay of past disturbances.
- Oscillatory motion to transient overshoot.
- The two-sample average to cancellation of alternating observations.

The central conceptual distinction will be **inertia in the measuring instrument versus persistence in the measured market**. An apparent continuation of movement after a price reversal may originate entirely within the filter.

### Parameters

| Parameter | Symbol | Default | Domain |
|---|---|---:|---|
| `shortestCyclePeriod` | \(L\) | 10 | Finite real number, \(L\geq2\) |

Explain why the period controls the coefficients rather than specifying a finite averaging window.

Use **5, 10 and 20 samples** throughout the principal experiments. These provide short, published-default and long settings with consistent twofold spacing.

Include the fractional value 10.5 and boundary value 2 in numerical checks rather than crowding the charts.

Document the default input components: bar close, quote midpoint and trade price.

### Mathematical formulation

Develop the calculation in stages:

1. Normalized analog Butterworth prototype.
2. Exponentially damped discrete poles.
3. Recursive feedback coefficients.
4. Unity-gain normalization.
5. Two-sample input averaging.
6. Streaming recurrence and initialization.

The defining equations will be:

\[
\begin{aligned}
\beta &= \frac{\sqrt{2}\pi}{L},\\
a &= e^{-\beta},\\
c_2 &= 2a\cos\beta,\\
c_3 &= -a^2,\\
c_1 &= 1-c_2-c_3,\\
y_t &= \frac{c_1}{2}(x_t+x_{t-1})
      +c_2y_{t-1}+c_3y_{t-2}.
\end{aligned}
\]

Derive the transfer function:

\[
H(z)=
\frac{\frac{c_1}{2}(1+z^{-1})}
     {1-c_2z^{-1}-c_3z^{-2}}.
\]

Establish the following properties mathematically:

- Stability from the pole radius \(a<1\).
- Unity gain at zero frequency.
- Exact cancellation at the Nyquist frequency.
- Half a sample of additional delay from the input average.
- Frequency-dependent group delay.
- The distinction between the nominal critical period and the actual digital half-power point.

Include a worked numerical example using the first three reference closes.

### Step response

Explain how a permanent level change exposes the filter's memory, latency, overshoot and settling behavior independently of market noise.

Measure:

- Initial response.
- First 10% and 90% crossings.
- Maximum overshoot and its offset.
- Subsequent excursions below the target.
- Settling time within a 2% band.
- Steady-state error.

Relate overshoot to the recursive poles and cumulative impulse-response weights.

### Frequency response

Explain amplitude attenuation, phase shift, phase delay and group delay separately.

Derive the low-frequency group delay:

\[
\tau(0)=\frac12+\frac{c_2+2c_3}{c_1}.
\]

Use it to examine Ehlers’ approximate lag descriptions rather than presenting a single delay as valid across all frequencies.

Discuss why suppressing high-frequency components does not reconstruct information already lost through sampling.

### Interpretation and limitations

Reconcile the market, step and frequency experiments.

Cover the trade-offs between attenuation and responsiveness, transient overshoot, initialization, irregular sampling, cascading filters, numerical limitations at very large periods and the consequences of changing the sampling interval.

End with a comparison against the simple moving average and exponential moving average, avoiding claims of universal superiority.

## 2. Figure inventory

I propose **six figures**, comprising two original explanatory diagrams and four reproducible studies.

| Figure | Asset | Purpose |
|---|---|---|
| 1 | `s01` | Market behavior and parameter sensitivity |
| 2 | `filter-structure.svg` | Recursive calculation and signal flow |
| 3 | `nyquist-cancellation.svg` | Cancellation of alternating observations |
| 4 | `s02` | Step response |
| 5 | `fr01` | Frequency response across three periods |
| 6 | `fr02` | Comparison with conventional moving averages |

### Figure 1 — Market behavior (`s01`)

- **Input:** Shared ANT one-minute trade-price dataset.
- **Selection:** December 11, 2026, 09:15–16:15, using the dataset's local clock labels.
- **History:** Shared last-2,048-observation selection with warmup enabled.
- **Settings:** SS(5), SS(10), SS(20).
- **Display:** Raw price and three overlays on the same price axis, with linear interpolation.

**Prediction:** Longer periods should suppress more rapid fluctuations but respond more slowly to sustained changes.

**Checks:** Identify a sustained directional movement and a reversal or ambiguous interval. Verify selected output values directly against the recurrence. Do not assume the proposed counterexample occurs before inspecting the data.

### Figure 2 — Filter structure

An original signal-flow diagram showing:

- Current and previous inputs.
- The two-element average.
- Feedforward coefficient \(c_1\).
- Two delayed outputs and their feedback coefficients.
- The summation producing the current output.

The diagram will distinguish the stored internal output from its public availability during initialization.

### Figure 3 — Nyquist cancellation

An original diagram contrasting constant, slowly changing and alternating inputs.

Show explicitly why an alternating sequence \(+A,-A,+A,-A,\ldots\) produces zero at the averaging stage, while a constant sequence passes unchanged.

Distinguish exact cancellation in the numerator from the eventual decay of an existing recursive transient.

### Figure 4 — Step response (`s02`)

Use the skill's standard deterministic step:

- Samples 0–127: 100.
- Samples 128–383: 110.
- No noise and no reset at the transition.
- SS(5), SS(10), SS(20), with the same colors as Figure 1.

The initial response follows directly from \(100+5c_1\).

| Period | Predicted first output | Derived low-frequency delay |
|---:|---:|---:|
| 5 | 103.252650 | 0.777237 samples |
| 10 | 101.265974 | 1.825321 samples |
| 20 | 100.395182 | 4.038666 samples |

These are analytical calculations, not measurements from generated charts.

**Prediction:** All three configurations should converge to 110, with damped overshoot and progressively slower settling as the period increases.

**Checks:** Measure the actual response arrays, peak offsets and settling times. Confirm sufficient tail length and distinguish genuine ringing from chart interpolation.

### Figure 5 — Frequency response (`fr01`)

- **Calculation:** `ifres`, signal length 1,024.
- **Settings:** SS(5), SS(10), SS(20).
- **Horizontal axis:** Logarithmic period, 2–256 samples.
- **Upper panel:** Relative amplitude in decibels.
- **Lower panel:** Wrapped phase in degrees.

**Prediction:** Increasing the period should shift the transition toward longer cycles, with all configurations approaching zero gain at Nyquist.

**Checks:**

- Compare selected actual FFT bins with the analytical transfer function.
- Account for the viewer's first-bin amplitude normalization.
- Distinguish the displayed frequency endpoint from an exact Nyquist measurement.
- Verify half-power periods and low-frequency group delays independently.
- Repeat with 2,048 samples to check finite-response truncation.

### Figure 6 — Comparison with conventional smoothers (`fr02`)

Compare:

- SS(10).
- SMA(5), following Ehlers’ book comparison.
- An EMA whose coefficient is selected to match the Super Smoother's measured half-power frequency.

Use identical input, frequency grid, normalization and plotting scales.

**Prediction:** The Super Smoother should exhibit stronger rejection near Nyquist than the EMA, while the SMA should exhibit its characteristic spectral nulls and sidelobes.

**Checks:** Report actual half-power frequencies, low-frequency delays and attenuation at selected periods. Explain any mismatch in effective smoothing rather than equating nominal period parameters.

## 3. Implementation reconciliation

The implementation review establishes several important editorial points.

| Topic | Proposed treatment |
|---|---|
| Parameter naming | Use `shortestCyclePeriod`, not the research prototype's `period`. |
| Coefficients | Use full-precision \(\sqrt{2}\) and \(\pi\), with angles in radians. |
| Initialization | Seed the previous input and both previous outputs with the first accepted sample. |
| Priming | Calculate internally from the first sample; expose the first result on the third accepted sample. |
| Missing observations | Return NaN without advancing the recursive state. |
| Infinite observations | Reject without advancing state; error delivery differs by language. |
| Reset | Clear histories and priming state while preserving configuration. |
| Storage | Constant memory and constant work per update. |

A useful worked example is the reference sequence:

\[
91.500,\quad94.815,\quad94.375.
\]

For \(L=10\), the library produces:

\[
\mathrm{NaN},\quad\mathrm{NaN},\quad92.7696354780799.
\]

Using the alternative AmiBroker-style initialization, while retaining the same precise coefficients, produces approximately \(96.1225600689282\) at the third observation.

This provides a concrete demonstration of why identical recurrences do not necessarily produce identical startup values.

I inspected the corresponding calculation paths in all five languages. Numerical cross-language parity will be verified during production rather than claimed from inspection alone.

## 4. Proposed appendices

- **Appendix A — From analog poles to the digital recurrence.** Pole mapping, denominator expansion, normalization and stability.
- **Appendix B — Amplitude, phase and group delay.** Transfer-function evaluation, the Nyquist zero, low-frequency delay and half-power calculation.
- **Appendix C — Initialization and numerical reproduction.** Worked reference sequence, alternative seeds, missing observations and finite-precision considerations.

## 5. Bibliography and evidence

Retain the supplied BibTeX keys where appropriate and expand the bibliography to include the earlier variant.

| Source | Intended use |
|---|---|
| Ehlers (2004), *Cybernetic Analysis for Stocks and Futures* | Historical predecessor and variant distinction. |
| Ehlers (2013), *Cycle Analytics for Traders* | Principal mathematical source, Equation 3-3. |
| Ehlers (2014), *Predictive and Successful Indicators* | Motivation, application and published implementation. |
| January 2014 *Traders’ Tips* | Platform-specific implementations and initialization. |
| Hamming, *Digital Filters* | Supporting filter theory, subject to edition and page verification. |

The local research collection contains the relevant book chapters and article transcriptions. External publication metadata, permanent links and cover-reuse permissions still require verification. Covers will be included only when their provenance and permitted use are established.

## 6. Planned deliverables

```text
notes/indicators/john-ehlers/super-smoother/
├── readme.md
├── references.bib
└── assets/
    ├── run.sh
    ├── filter-structure.svg
    ├── nyquist-cancellation.svg
    ├── step-up.json
    ├── step-up.csv
    ├── s01.json / .html / .svg
    ├── s02.json / .html / .svg
    ├── fr01.json / .html / .svg
    └── fr02.json / .html / .svg
```

The charts will use the shared `istudy` and `ifres` tooling, with standalone HTML and matching SVG exports. Numerical arrays will be checked before interpretation, followed by visual inspection at full size and article width.

**Approval requested:** Do you approve this outline, the three-period comparison (5, 10, 20), and the six proposed figures?

Following the skill's planning instructions, I have stopped before creating files or generating figures. The requested directory is reserved as the destination for the approved entry.

## Activity

    $ git status --short; rg --files --hidden notes readme -g 'AGENTS.md'; cat notes/indicators/shared/skills/indicator-description/SKILL.md; wc -l readme/indicators/john-ehlers/super-smoother/description.md; ls -la notes/indicators/john-ehlers/super-smoother/; ls notes/indicators/john-ehlers/ | head -60
     Starting up Docker
    sudo: /etc/sudo.conf is owned by uid 65534, should be 0
    sudo: The "no new privileges" flag is set, which prevents sudo from running as root.
    sudo: If sudo is running in a container, you may need to adjust the container configuration to disable the flag.
    __        _______ _     ____ ___  __  __ _____   _____ ___
    \ \      / / ____| |   / ___/ _ \|  \/  | ____| |_   _/ _ \
     \ \ /\ / /|  _| | |  | |  | | | | |\/| |  _|     | || | | |
      \ V  V / | |___| |__| |__| |_| | |  | | |___    | || |_| |
       \_/\_/  |_____|_____\____\___/|_|  |_|_____|   |_| \___/
    
     ____    _    __  _____    ____             _____
    / ___|  / \   \ \/ / _ \  |  _ \  _____   _| ____|_ ____   __
    \___ \ / _ \   \  / | | | | | | |/ _ \ \ / /  _| | '_ \ \ / /
     ___) / ___ \  /  \ |_| | | |_| |  __/\ V /| |___| | | \ V /
    |____/_/   \_\/_/\_\___/  |____/ \___| \_/ |_____|_| |_|\_/
    
    Ubuntu 24.04.4 LTS installed successfully.
    The following tools have been installed.
    ---------------------------------------------
     -> k9s [0.50.18] : View kubernetes clusters in a terminal
    Error: failed to get token: expected an empty error but received: AzureCLICredential: ERROR: The command failed with an unexpected error. Here is the traceback:
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-30.21-15-26.account_get-access-token.78.log'
    Traceback (most recent call last):
      File "/opt/az/lib/python3.12/site-packages/knack/cli.py", line 233, in invoke
        cmd_result = self.invocation.execute(args)
                     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/commands/__init__.py", line 521, in execute
        self.cli_ctx.raise_event(EVENT_INVOKER_PRE_CMD_TBL_TRUNCATE,
      File "/opt/az/lib/python3.12/site-packages/knack/cli.py", line 170, in raise_event
        func(self, **kwargs)
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/azlogging.py", line 95, in init_command_file_logging
        self._init_command_logfile_handlers(metadata_logger, args)  # pylint: disable=protected-access
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/azlogging.py", line 115, in _init_command_logfile_handlers
        logfile_handler = logging.FileHandler(log_file_path, encoding=LOG_FILE_ENCODING)
                          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/logging/__init__.py", line 1231, in __init__
        StreamHandler.__init__(self, self._open())
                                     ^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/logging/__init__.py", line 1263, in _open
        return open_func(self.baseFilename, self.mode,
               ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-30.21-15-26.account_get-access-token.78.log'
    To check existing issues, please visit: https://github.com/Azure/azure-cli/issues
    
    Unable to connect to the server: getting credentials: exec: executable kubelogin failed with exit code 1
     -> kubectl [1.33.2] : Command line tool to view and manage kubernetes clusters
     -> kubelogin [0.1.7] : client-go credential (exec) plugin implementing azure authentication
     -> kind [0.30.0] : Manage local kubernetes clusters for testing
     -> helm [3.19.1] : Managed helm packages for kubernetes
     -> flux [2.2.3] : Enables application deployment and GitOps on Kubernetes
     -> kubectl-oidc_login [1.32.2] : Kubernetes OpenID Connect (OIDC) authentication plugin for kubectl
     -> kubeseal [0.28.0] : Utility to Encrypt secrets which can be decrypted only by kubeseal controller in our cluster
     -> make [4.3] : Build automation tool
    ERROR: The command failed with an unexpected error. Here is the traceback:
    ERROR: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-30.21-15-27.version.194.log'
    Traceback (most recent call last):
      File "/opt/az/lib/python3.12/site-packages/knack/cli.py", line 233, in invoke
        cmd_result = self.invocation.execute(args)
                     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/commands/__init__.py", line 521, in execute
        self.cli_ctx.raise_event(EVENT_INVOKER_PRE_CMD_TBL_TRUNCATE,
      File "/opt/az/lib/python3.12/site-packages/knack/cli.py", line 170, in raise_event
        func(self, **kwargs)
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/azlogging.py", line 95, in init_command_file_logging
        self._init_command_logfile_handlers(metadata_logger, args)  # pylint: disable=protected-access
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/site-packages/azure/cli/core/azlogging.py", line 115, in _init_command_logfile_handlers
        logfile_handler = logging.FileHandler(log_file_path, encoding=LOG_FILE_ENCODING)
                          ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/logging/__init__.py", line 1231, in __init__
        StreamHandler.__init__(self, self._open())
                                     ^^^^^^^^^^^^
      File "/opt/az/lib/python3.12/logging/__init__.py", line 1263, in _open
        return open_func(self.baseFilename, self.mode,
               ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    OSError: [Errno 30] Read-only file system: '/home/dev/.azure/commands/2026-12-30.21-15-27.version.194.log'
    To check existing issues, please visit: https://github.com/Azure/azure-cli/issues
     -> az [] : Azure management CLI
     -> dotnet [11.0.100] : .NET framework
     -> git [2.50.1] : Git Repository
     -> npm [12.2.3] : Package manager
     -> node [26.13.0] : node js
     -> pwsh [7.6.0] : Powershell core
     -> python3 [3.14.3] : Python 3
     -> copilot [1.0.32] : GitHub Copilot CLI
     -> opencode [1.19.6] : OpenCode CLI
     -> Failed to start docker
    ✗ (-1) • 24m 59s

## User

please implement this plan

## Assistant

I’ll check the chart tools and source records, then build the approved figures and entry.

## Activity

    $ git status --short; ls -la notes/indicators/john-ehlers/super-smoother; rg --files --hidden notes -g AGENTS.md; ls -l go/{istudy,ifres}; which go zig cargo node chromium; node -p 'require.resolve("playwright")'; ls /tmp | rg 'playwright|chrom|svg'; ls ~/.cache/ms-playwright; cat notes/indicators/shared/skills/indicator-description/{templates/run.sh,templates/description.md,references/quality-review.md}
    ?? codex-session-01a2c85f-6fe7-7143-b40a-2eebcd822eb6.md
    ls: cannot access 'notes/indicators/john-ehlers/super-smoother': No such file or directory
    -rwxr-xr-x 1 dev dev 8583204 Dec 29 21:48 go/ifres
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    /usr/local/bin/go
    /usr/local/bin/zig
    /home/dev/.cargo/bin/cargo
    /home/dev/.nvm/versions/node/v26.13.0/bin/node
    node:internal/modules/cjs/loader:1607
      throw err;
      ^
    
    Error: Cannot find module 'playwright'
    Require stack:
    - /home/dev/repos/chi/zpano/[eval]
        at Module._resolveFilename (node:internal/modules/cjs/loader:1603:15)
        at wrapResolveFilename (node:internal/modules/cjs/loader:1145:27)
        at resolveForCJSWithHooks (node:internal/modules/cjs/loader:1196:12)
        at require.resolve (node:internal/modules/helpers:336:31)
        at [eval]:1:9
        at runScriptInThisContext (node:internal/vm:219:10)
        at node:internal/process/execution:485:12
        at [eval]-wrapper:6:24
        at runScriptInContext (node:internal/process/execution:483:60)
        at evalFunction (node:internal/process/execution:317:30) {
      code: 'MODULE_NOT_FOUND',
      requireStack: [ '/home/dev/repos/chi/zpano/[eval]' ]
    }
    
    Node.js v26.13.0
    chromium-1228
    chromium_headless_shell-1228
    ffmpeg-1011
    #!/usr/bin/env bash
    set -euo pipefail
    shopt -s nullglob
    assets=$(cd "$(dirname "$0")" && pwd)
    shared=$(cd "${INDICATOR_SHARED:-$assets/../../../shared}" && pwd)
    charts=()
    for settings in "$assets"/s[0-9][0-9]*.json "$assets"/fr[0-9][0-9]*.json; do
        name=$(basename "$settings" .json)
        [[ $name =~ ^(s|fr)[0-9]+$ ]] || continue
        if [[ $name == fr* ]]; then
            "$shared/make-fres.sh" "$assets" "$name"
        else
            "$shared/make-study.sh" "$assets" "$name"
        fi
        charts+=("$assets/$name.html")
    done
    if (( ${#charts[@]} == 0 )); then
        echo 'No sNN.json or frNN.json settings found' >&2
        exit 1
    fi
    if [[ ${1:-} == --svg ]]; then
        node "$shared/skills/indicator-description/scripts/export-svg.cjs" "${charts[@]}"
    fi
    Use the Markdown inside the fence as the article skeleton. Links in it resolve from the completed article directory, not from this template.
    
    ```md
    # [Full indicator name] ([abbreviation])
    
    [Define the quantity, input, calculation, output, time reference and variant in a short lead. Replace all prompts; omit an unused abbreviation.]
    
    ## History and development
    
    [Origins, original problem, verified publications, later developments and variants, with author–date citations.]
    
    ## Purpose and trading applications
    
    [Questions the reading answers, a practical comparison and a counterexample.]
    
    ![Describe the visible relationship between input and output](assets/s01.svg)
    
    *Figure 1. [Market, sample interval, settings, observation and qualification.]* [Interactive chart](assets/s01.html)
    
    ## Intuition
    
    [Operation in words, physical correspondence, conceptual distinction, prediction and limits. Insert a local explanatory SVG when useful.]
    
    ## Parameters
    
    | Parameter and symbol | Units and domain | Default or required | Meaning and effect |
    |---|---|---|---|
    | [Name, symbol] | [Units, restrictions] | [Verified value] | [Effect, interactions, figure] |
    
    [Replace a small table with prose when clearer. Explain the chart comparing settings.]
    
    ## Mathematical formulation
    
    [Inputs, notation, derivation, seeds, first valid sample, exceptional cases, units and output interpretation. Link long derivations to appendices.]
    
    ## Step response
    
    [Initial state, step levels and index, settings, chart, measurements, overshoot or undershoot and mechanism.]
    
    ## Frequency response
    
    [Applicable theory or reason for empirical analysis, stimulus, chart, parameter comparison, interpretation and limits.]
    
    ## Interpretation and limitations
    
    [Connect the experiments to market behavior. Explain what cannot be inferred and why.]
    
    ## References
    
    [BibTeX](references.bib)
    
    [Alphabetical APA 7 entries for cited works. Place permitted covers with historical discussion or the appropriate entry.]
    
    ## Appendix A. [Derivation or supplementary comparison]
    
    [Include only when needed.]
    ```
    # Publication review
    
    Review the actual entry and artifacts, not just the outline. Fix errors within the approved scope. In review-only mode identify the affected section, evidence, consequence and proposed correction without modifying files.
    
    ## Read as a trader
    
    - Can the lead identify the exact measurement, inputs, output units and variant? Can the reader find the same core topics as in other entries? Remove template prompts and narrative staging.
    - For each trading question, locate the observed feature, the interpretation and a concrete case in which the inference fails. Check information availability at decision time, retrospective revisions and selection bias. A single favorable interval is not a backtest.
    - Does the physical comparison predict a visible effect, and does the conceptual distinction explain a limit on interpretation? Remove analogies that do not survive the mathematics. Check clarity against [the style guide](writing-style.md).
    
    ## Read as a mathematician
    
    - Recalculate a nontrivial value independently from the definition. Verify notation, signs, units, order of updates, seeds, first valid sample, limiting cases, guards and missing inputs. Render the inline and display LaTeX, including tables and appendix references. Match the source variant, settings and equations to the charted implementation.
    - Check every numerical parameter and distinguish requirements, defaults, published choices and experiment values. Inspect the five implementations where available; compare actual vectors if claiming numerical parity. Report untested paths or discrepancies.
    - Verify the first changed step index, prior settling, reference level, peak offsets, observation horizon and the meaning of any overshoot percentage. For a non-tracking output check the chosen alternative metric. Verify the frequency axis, gain reference, units, clipping and phase validity. For a nonlinear or adaptive method require controlled periodic evidence and an explicit limit on generalization.
    
    ## Read as a maintainer
    
    - From the article directory run `bash assets/run.sh` for the new template, with `--svg` when available. Follow [manual export](indicator-study.md) otherwise. Verify each recipe, input and `include` path. Check every numbered settings stem against a fresh HTML and SVG. Preserve tuned runners and confirm all requested charts are reproducible.
    - Check a value or event per figure against underlying output, not a screenshot. Open standalone HTML offline and SVG outside the viewer. Inspect full and article sizes, line identities, gradients, units, legibility, clipping, dark background, transitions, axes and warmup gaps. Check that no comparison depends solely on hover or a color name.
    - Verify links from their containing files, figure numbers, descriptive alt text, captions, sources, cover edition or issue, credits and reuse terms. Ensure original diagrams are self-contained SVGs. Resolve all citations, including those in captions and appendices, against the alphabetical APA 7 list and unique BibTeX records in both directions. Verify locators and distinguish metadata access from reading the work.
    - Inspect the file inventory, `git status --short` and `git diff --check` when available. Confirm new files are trackable and no unintended settings, binaries, temporary data/layout JSON, dependencies, machine-specific paths or sibling changes enter the deliverable. Preserve pre-existing unrelated edits.
    
    Report the destination, variant, generated figures, reproduction commands, evidence checked and any unresolved source, computational or visual issues. If required evidence or artwork is missing, identify the entry as a draft and state the next concrete step. An unavailable optional cover does not by itself block publication.
    ✓ • 24ms

## Activity

    $ rg --files --hidden --no-ignore /home/dev -g 'package.json' 2>/dev/null | rg '/(playwright|katex|mathjax|markdown-it|marked)/package.json' | head -35; cat notes/indicators/shared/skills/indicator-description/{references/synthetic-data.md,examples/writing-examples.md} | head -80; cat notes/indicators/shared/skills/indicator-description/references/indicator-study.md | sed -n '28,70p'; cat go/indicators/common/exponentialmovingaverage/params.go; head -100 notes/indicators/shared/skills/indicator-description/scripts/export-svg.cjs; ls -la ts/node_modules/.bin/{jasmine,tsc}; cat ts/package.json | head -60
    /home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/node_modules/katex/package.json
    /home/dev/repos/OASLibrary/node_modules/marked/package.json
    /home/dev/repos/DS4/node_modules/protobufjs/cli/node_modules/marked/package.json
    /home/dev/repos/DS4/node_modules/protobufjs/cli/node_modules/markdown-it/package.json
    /home/dev/repos/DS4/node_modules/protobufjs/cli/node_modules/@types/markdown-it/package.json
    /home/dev/.npm/_npx/ba4b5775a0ab44e2/node_modules/onnx-proto/node_modules/protobufjs/cli/node_modules/marked/package.json
    /home/dev/.npm/_npx/ba4b5775a0ab44e2/node_modules/onnx-proto/node_modules/protobufjs/cli/node_modules/markdown-it/package.json
    /home/dev/.npm/_npx/ba4b5775a0ab44e2/node_modules/onnx-proto/node_modules/protobufjs/cli/node_modules/@types/markdown-it/package.json
    /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/package.json
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/marked/package.json
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/mermaid/node_modules/marked/package.json
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/mermaid/node_modules/katex/package.json
    /home/dev/.nvm/versions/node/v24.15.0/lib/node_modules/@mermaid-js/mermaid-cli/node_modules/katex/package.json
    /home/dev/.nvm/versions/node/v26.13.0/lib/node_modules/@usebruno/cli/node_modules/markdown-it/package.json
    /home/dev/.cache/typescript/6.0/node_modules/@types/mathjax/package.json
    /home/dev/repos/DS4/ds4.client/node_modules/marked/package.json
    /home/dev/repos/chi/Mbng/node_modules/katex/package.json
    /home/dev/repos/chi/Mbng/node_modules/@types/mathjax/package.json
    /home/dev/repos/chi/Mbng/node_modules/@types/katex/package.json
    /home/dev/repos/chi/Mbng/node_modules/mathjax/package.json
    # Synthetic data: an input with a known answer
    
    Use a controlled input to distinguish mechanisms that look alike on prices. State the hypothesis, known input, parameter held constant and measurable discrepancy. Count in samples. Dates in these examples are synthetic labels; they do not identify observed markets.
    
    ## Generate a reproducible CSV
    
    The [Node helper](../scripts/generate-synthetic.cjs) calls the same `generateDataset` and `formatCsv` functions as `notes/indicators/shared/synthetic-data.html`, via `shared/generators.js`. No npm dependencies. Reuse an identical dataset if available. Otherwise keep each recipe and CSV in the article's `assets/`, with the generation command in the reproduction notes. Do not overwrite a shared fixture. With `assets` set as in [study setup](indicator-study.md), for a new input:
    
    ```sh
    shared=notes/indicators/shared
    skill=$shared/skills/indicator-description
    cp -n "$skill/recipes/step-up.json" "$assets/step-up.json"
    node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"
    ```
    
    Example settings fragment for `s02.json` alongside that CSV:
    
    ```json
    {
      "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
      "layout": { "nav": false, "volumeInPricePane": false, "interpolation": "linear", "margin": { "right": 36 } }
    }
    ```
    
    Use the [complete step template](../templates/step-response.json) or replace the whole market `include` and market-only layout (including intraday ticks) with the fragment. Keep the `indicators` array. Check first and last rows, count, transition index and extrema. Set `data.type` to the actual entity and match CSV options. A synthetic bar's extra fields are generated, not independent evidence.
    
    ## Starting recipes
    
    | Recipe | Construction and check |
    |---|---|
    | [Step up](../recipes/step-up.json) | 128 samples at 100, then 256 at 110. Index 128 is the first change, not the last old sample. Extend both plateaus for slow filters. Reverse levels for a downward test. Zoom around the transition without discarding warmup. |
    | [Linear period sweep](../recipes/linear-period-sweep.json) | 96 warmup samples (12 periods of 8), then 1024 sweep samples from period 8 toward 40, one way. Check the generator's phase convention before reporting pointwise errors. Test inside the estimator's search band first, then deliberately near a boundary. |
    | [Three sinusoids](../recipes/three-sinusoids.json) | 768 samples, equal amplitudes 2, periods 8, 16 and 32, zero starting phases. Constant offset plus cosines; mean 100 over whole cycles. The waveform repeats every 32 samples. These are harmonically related; use a second, non-harmonic set to distinguish fundamental detection from spectral resolution. |
    
    For a single stationary tone, save the following as `tone-24.json` in the article's `assets/` and generate `tone-24.csv` using the same helper. Change `data.file`, `key`, `mnemonic` and `description` in a copy of the scalar study settings. Use one CSV per stimulus and multiple indicator settings on that same CSV.
    
    ```json
    {
      "entityKind": "scalar", "generatorKind": "sinusoid", "sampleCount": 1024,
      "waveform": { "offsetSamples": 0, "noiseAmplitudeFraction": 0, "repetitionsCount": 0 },
      "sinusoid": { "minimalValue": 98, "amplitude": 2, "period": 24, "phaseInPi": 0 }
    }
    ```
    
    The generator evaluates $x_t=m+A+A\cos(2\pi t/P+\phi)$, where $m$ is `minimalValue` and $\phi$ is `phaseInPi` times $\pi$. For center 100 and amplitude 2, set the minimum to 98, not 100. The first sample is 102. For amplitude 4 at the same center, use 96. The generated textual formula may omit the offset; verify CSV values rather than copying its label. For multiple tones the center adds the sum of component amplitudes to `minimalValue`.
    
    For a sweep the local phase **increment** is proportional to $1/P_t$. A linearly increasing period produces a curved frequency trajectory. Do not substitute $\cos(2\pi t/P_t)$ for integrated phase. Compare estimated period against the known schedule at the correct time; if lag-aligning, show or report the original error too. A trailing estimator sees a range of periods, not just the last one.
    
    For a spectrum first run one tone at a time. Estimate how many periods the analysis window contains and whether adjacent frequencies are resolvable. Then combine tones. A normalized autocorrelation heatmap can show one dominant ridge even when three tones were injected. Try enhancement off, inspect raw values and check whether the axis is lag, period or frequency. Don't promise three stripes or conflate a dominant-cycle line with a power measurement.
    
    ## Customize without changing the mathematics
    
    Start with a copy of the nearest recipe. The common keys are `entityKind` (`scalar`, `trade`, `bar`, `quote`), `generatorKind`, `sampleCount`, and the generator-specific object. Inspect available defaults with `node -p "require('./notes/indicators/shared/generators.js').defaultConfig()"`. Specify anything material to the experiment, especially `waveform.offsetSamples`, `waveform.waveformSamples`, `waveform.repetitionsCount`, `waveform.noiseAmplitudeFraction`, `waveform.noiseSeed`, and `time.startDate`/`time.timeGranularity`. Noise is multiplicative: the same fraction at a different baseline is a different experiment. Record seeds for stochastic paths. Confirm generator-specific framing rather than assuming every control applies to every waveform.
    
    Other choices: `sinusoid` for gain and delay at one period, `square` for repeated jumps, `sawtooth` for ramps, `gbm` and `fbm` for specified stochastic diagnostics. For an interactive experiment open the local synthetic-data viewer, choose generator and entity, set sample framing, time grid, noise and CSV options, inspect the preview, export the CSV and adapt the displayed settings snippet. Save the choices in a recipe and compare the script output before claiming reproducibility.
    # Three treatments of the same material
    
    These passages illustrate editorial decisions. They are not historical evidence, a bibliography or substitute captions. Check the relevant sources and charts before stating observations in an entry.
    
    ## Definition
    
    **Weak:** The moving average is a powerful and popular tool for identifying trends.
    
    **Essay:** What does a twenty-day average remember about the first of those days? Exactly as much as it remembers about the last.
    
    **Entry:** The simple moving average (SMA) is the arithmetic mean of the most recent $N$ observations, including the current observation. Each contributes a weight of $1/N$. When applied to closing prices, the result has the same units as the price.
    
    ## Historical attribution
    
    **Weak:** Wilder was the first to discover overbought markets.
    
    **Essay:** The name “relative strength” invites a search for a second security. Wilder's calculation contains only one.
    
    **Entry:** Wilder (1978) described the relative strength index (RSI) in *New Concepts in Technical Trading Systems*. In this construction, the comparison is between gains and losses in one series. It does not require the price of a benchmark security.
    
    The entry attributes a particular description without asserting priority for a broader idea. In an actual article verify the edition and supply the matching reference and BibTeX record.
    
    ## Derivation and interpretation
    
    **Weak:** The formula clearly shows that the average follows the trend.
    ## Write the input, not the generated layout
    
    The [working study template](../templates/study.json) compares three SMAs. A study object has `description`, optional `include`, `data`, optional `layout` and `indicators`. `data` and `indicators` are required after inheritance. Each file may include one parent, relative to itself. Nested objects merge, arrays are replaced by the nearer layer. No cycles. A relative CSV path is resolved first from the file supplying `data.file`, then the process working directory. Keep the former unambiguous.
    
    - Default include: `../../../shared/data/ant-settings.json` from an entry's `assets/`. This fixture describes ANT one-minute closing prices and volumes as `trade` records, including global and US sessions. The shared settings emit the last 2048 records with prior warmup, select 09:15–16:15 on 2026-12-11 in local clock time and mark session boundaries. Distinguish the visible selection from the full data window. Don't assume uninterrupted minutes or quote provenance beyond the fixture. Use `%H:%M` ticks for one day, a date plus time across days.
    - `data` accepts `file`, `type`, `delimiter` (usually `;`), `hasHeader`, `key`, `mnemonic`, `description`, `dataTimeZone`, `from`, `to`, `last`, `warmup`. `last` follows the date filters. `warmup: true` feeds earlier rows without emitting them. `layout.selection` only chooses the visible interval. `local` preserves clock labels; specify `UTC`, an offset or an IANA zone deliberately when needed. Never silently reinterpret exchange-local times as UTC instants.
    - CSV rows: `trade` = `time;price[;volume]`; `ohlcv`/`bar` = `time;open;high;low;close[;volume]`; `scalar` = `time;value`; `quote` = `time;askPrice;bidPrice[;askSize;bidSize]` (ask first). Use ordered timestamps, dot decimals, `YYYY-MM-DD` or `YYYY-MM-DD HH:MM:SS` as appropriate. Blank and `#`/`//` comment lines are ignored. For candles use actual OHLCV and an appropriate bar view. Do not inherit ANT selections or session annotations for unrelated data.
    - Each entry needs the factory `identifier`, optional `params` object, optional stable `key`, `pane` (`price`, `own`, `none`), `horizontals` and `outputs`. Use settings names from the factory, not constructor internals. Choose a compatible entity and component. Omit explicit component settings when the default is intended.
    - `outputs` maps zero-based **string** indexes to overrides. Check the metadata order before selecting. `enabled`, `key`, `mnemonic`, `pane`, `group`, `color`, `width`, `dash`, `interpolation`, `renderAs` (`line`/`lineArea` for scalars), `baseline`, `gradient`, `invertGradient` and `horizontals` control presentation. Put like units in the same `group` and different units in separate panes. For heatmap plus period, check the period axis really matches the scalar. Example:
    
    ```json
    {
      "identifier": "autoCorrelationPeriodogram",
      "params": { "source": "article", "minPeriod": 8, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
      "outputs": {
        "0": { "group": "period", "gradient": ["#100b21", "#543387", "#db4771", "#ffc857"] },
        "1": { "group": "period", "color": "#ffffff", "width": 1, "interpolation": "linear" }
      }
    }
    ```
    
    - `layout` controls `width`, `widthMin`, `margin`, `axisLeft`, `axisRight`, `linearView`, `nav`, `crosshair`, `volumeInPricePane`, `volumeLogScale`, `timeTicksFormat`, `timeAnnotationFormat`, `pricePaneHeight`, `indicatorPaneHeight`, `heatmapPaneHeight`, `interpolation` and `selection`. Prefer linear joins; decorative splines can invent extrema. `indicatorPanes` patches generated panes by index. Pane `annotations`, `lines`, `bands`, `lineAreas` and `horizontals` append to generated overlays. For RSI levels try `"horizontals":[{"value":30,"color":"#999999"},{"value":70,"color":"#999999"}]`. Check the y-domain after adding references. Study existing shared `pricePane.annotations` for `zone-daily` and `vline-daily` examples. The local `heatmap-editor.html` can help choose a gradient.
    
    ## Run and inspect
    
    ```sh
    bash "$assets/run.sh"
    "$shared/make-study.sh" "$assets" s01
    ```
    
    The first command builds all numbered settings in the new template, the second only one. Older runners may require `(cd "$assets" && bash run.sh)` and may list each chart explicitly. Extend them without losing existing figures. The wrapper runs `istudy <settings.json> [output-prefix-or-dir]` then `node make-study.cjs data.json layout.json output.html`, cleaning only its temporary pair. For measurement or debugging keep the pair outside the checkout:
    
    ```sh
    scratch=$(mktemp -d)
    go/istudy "$assets/s01.json" "$scratch/check"
    node "$shared/make-study.cjs" "$scratch/check-data.json" "$scratch/check-layout.json" "$scratch/check.html"
    ```
    
    Default filenames are `study-data.json` and `study-layout.json`. An existing directory or trailing slash puts those names there. A prefix yields `PREFIX-data.json` and `PREFIX-layout.json`. Compare primary timestamps with output arrays, including `null` warmup samples; inspect series keys, pane membership and values before assuming a rendering problem. Change the source settings, not the embedded HTML, and regenerate.
    
    Other direct entry points: `PYTHONPATH=. python3 -m py.cmd.istudy`, `node --loader ./ts/loader.js ts/dist/cmd/istudy/main.js` after `(cd ts && npm run build)`, `rs/target/release/istudy`, `zig/zig-out/bin/istudy`. Append settings and output arguments. Their sources are under `py/cmd`, `ts/cmd`, `rs/src/cmd`, `zig/src/cmd` and `go/cmd`. The same locations apply to `ifres`.
    
    ## Export either viewer
    package exponentialmovingaverage
    
    import "zpano/entities"
    
    // ExponentialMovingAverageLengthParams describes parameters to create an instance of the indicator
    // based on length.
    type ExponentialMovingAverageLengthParams struct {
        // Length is the length (the number of time periods, ℓ) of the moving window to calculate the average.
        //
        // The value should be greater than or equal to 1.
        Length int
    
        // FirstIsAverage indicates whether the very first exponential moving average value is
        // a simple average of the first 'period' (the most widely documented approach) or
        // the first input value (used in Metastock).
        FirstIsAverage bool
    
        // BarComponent indicates the component of a bar to use when updating the indicator with a bar sample.
        //
        // If zero, the default (BarClosePrice) is used and the component is not shown in the indicator mnemonic.
        BarComponent entities.BarComponent
    
        // QuoteComponent indicates the component of a quote to use when updating the indicator with a quote sample.
        //
        // If zero, the default (QuoteMidPrice) is used and the component is not shown in the indicator mnemonic.
        QuoteComponent entities.QuoteComponent
    
        // TradeComponent indicates the component of a trade to use when updating the indicator with a trade sample.
        //
        // If zero, the default (TradePrice) is used and the component is not shown in the indicator mnemonic.
        TradeComponent entities.TradeComponent
    }
    
    // ExponentialMovingAverageSmoothingFactorParams describes parameters to create an instance of the indicator
    // based on smoothing factor.
    type ExponentialMovingAverageSmoothingFactorParams struct {
        // SmoothingFactor is the smoothing factor, α in (0,1), of the exponential moving average.
        //
        // The equivalent length ℓ is:
        //    ℓ = 2/α - 1, 0<α≤1, 1≤ℓ.
        SmoothingFactor float64
    
        // FirstIsAverage indicates whether the very first exponential moving average value is
        // a simple average of the first 'period' (the most widely documented approach) or
        // the first input value (used in Metastock).
        FirstIsAverage bool
    
        // BarComponent indicates the component of a bar to use when updating the indicator with a bar sample.
        //
        // If zero, the default (BarClosePrice) is used and the component is not shown in the indicator mnemonic.
        BarComponent entities.BarComponent
    
        // QuoteComponent indicates the component of a quote to use when updating the indicator with a quote sample.
        //
        // If zero, the default (QuoteMidPrice) is used and the component is not shown in the indicator mnemonic.
        QuoteComponent entities.QuoteComponent
    
        // TradeComponent indicates the component of a trade to use when updating the indicator with a trade sample.
        //
        // If zero, the default (TradePrice) is used and the component is not shown in the indicator mnemonic.
        TradeComponent entities.TradeComponent
    }
    
    // DefaultLengthParams returns a ExponentialMovingAverageLengthParams value populated with conventional defaults.
    func DefaultLengthParams() *ExponentialMovingAverageLengthParams {
        return &ExponentialMovingAverageLengthParams{
            Length: 20,
        }
    }
    
    // DefaultSmoothingFactorParams returns a ExponentialMovingAverageSmoothingFactorParams value populated with conventional defaults.
    func DefaultSmoothingFactorParams() *ExponentialMovingAverageSmoothingFactorParams {
        return &ExponentialMovingAverageSmoothingFactorParams{
            SmoothingFactor: 0.0952,
        }
    }
    'use strict';
    
    const { resolve } = require('node:path');
    const { pathToFileURL } = require('node:url');
    const { readFile, rename, rm } = require('node:fs/promises');
    
    async function exportChart(browser, file) {
        if (!file.endsWith('.html')) throw new Error('Expected a local .html file');
        const output = resolve(file.slice(0, -5) + '.svg');
        const temporary = `${output}.${process.pid}.tmp`;
        const page = await browser.newPage({
            viewport: { width: 1440, height: 1100 }, deviceScaleFactor: 1,
            colorScheme: 'dark', timezoneId: 'UTC', locale: 'en-US', acceptDownloads: true,
        });
        const errors = [];
        page.setDefaultTimeout(15000);
        page.on('pageerror', error => errors.push(error.message));
        page.on('console', message => {
            if (message.type() === 'error') errors.push(message.text());
        });
        try {
            await page.route(/^https?:/, route => route.abort());
            await page.goto(pathToFileURL(resolve(file)).href);
            await page.selectOption('#theme-select', 'dark');
            await page.locator('#chart-svg svg').first().waitFor({ state: 'visible' });
            await page.evaluate(async () => {
                await document.fonts.ready;
                await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)));
                if (document.documentElement.dataset.theme !== 'dark') throw new Error('Theme is not dark');
            });
            const [download] = await Promise.all([
                page.waitForEvent('download'), page.click('#btn-save-svg'),
            ]);
            await download.saveAs(temporary);
            const svg = await readFile(temporary, 'utf8');
            const valid = await page.evaluate(source => {
                const parsed = new DOMParser().parseFromString(source, 'image/svg+xml');
                return parsed.documentElement.localName === 'svg' && !parsed.querySelector('parsererror') &&
                    !!parsed.querySelector('path,polyline,line,image') && !!parsed.querySelector('text');
            }, svg);
            if (!valid || errors.length) throw new Error('Invalid or incomplete chart export');
            await rename(temporary, output);
            console.log(output);
        } catch (error) {
            throw new Error([error.message, ...errors].join('; '));
        } finally {
            await rm(temporary, { force: true });
            await page.close();
        }
    }
    
    async function main(files) {
        if (!files.length) throw new Error('Usage: node export-svg.cjs chart.html [other.html ...]');
        const { chromium } = require('playwright');
        const browser = await chromium.launch();
        try {
            for (const file of files) {
                try {
                    await exportChart(browser, file);
                } catch (error) {
                    console.error(`${file}: ${error.message}`);
                    process.exitCode = 1;
                }
            }
        } finally {
            await browser.close();
        }
    }
    
    main(process.argv.slice(2)).catch(error => {
        console.error(`${error.message}\nCheck Playwright and Chromium, or use Save SVG in the viewer.`);
        process.exitCode = 1;
    });
    lrwxrwxrwx 1 dev dev 25 Apr 13  2026 ts/node_modules/.bin/jasmine -> ../jasmine/bin/jasmine.js
    lrwxrwxrwx 1 dev dev 21 Apr 13  2026 ts/node_modules/.bin/tsc -> ../typescript/bin/tsc
    {
      "name": "@zpano/ts",
      "version": "1.0.0",
      "type": "module",
      "private": true,
      "description": "Multi-module financial library — TypeScript implementation",
      "scripts": {
        "build": "tsc",
        "test": "npm run build && node --loader ./loader.js node_modules/.bin/jasmine --config=jasmine.json",
        "clean": "rimraf dist"
      },
      "devDependencies": {
        "@types/jasmine": "^5.1.4",
        "@types/node": "^20.11.0",
        "jasmine": "^5.1.0",
        "rimraf": "^5.0.5",
        "typescript": "^5.3.3"
      }
    }
    ✓ • 2.38s

## Activity

    $ cat notes/indicators/shared/skills/indicator-description/examples/writing-examples.md; sed -n '28,65p' notes/indicators/shared/skills/indicator-description/references/indicator-study.md; rg -n 'case core.ExponentialMovingAverage' go/indicators/factory/factory.go -A25; rg -n 'dash|lineWidth|strokeWidth|lineStyle' notes/indicators/shared/indicator-study.html | head -20; cat notes/indicators/shared/make-fres.sh | head -72; rg -n 'alpha|smoothingFactor|smoothing' go/indicators/common/exponentialmovingaverage/exponentialmovingaverage.go | head -30; cat ts/jasmine.json | head -28; ls -l notes/indicators/shared/make-*.sh; which apply_patch
    # Three treatments of the same material
    
    These passages illustrate editorial decisions. They are not historical evidence, a bibliography or substitute captions. Check the relevant sources and charts before stating observations in an entry.
    
    ## Definition
    
    **Weak:** The moving average is a powerful and popular tool for identifying trends.
    
    **Essay:** What does a twenty-day average remember about the first of those days? Exactly as much as it remembers about the last.
    
    **Entry:** The simple moving average (SMA) is the arithmetic mean of the most recent $N$ observations, including the current observation. Each contributes a weight of $1/N$. When applied to closing prices, the result has the same units as the price.
    
    ## Historical attribution
    
    **Weak:** Wilder was the first to discover overbought markets.
    
    **Essay:** The name “relative strength” invites a search for a second security. Wilder's calculation contains only one.
    
    **Entry:** Wilder (1978) described the relative strength index (RSI) in *New Concepts in Technical Trading Systems*. In this construction, the comparison is between gains and losses in one series. It does not require the price of a benchmark security.
    
    The entry attributes a particular description without asserting priority for a broader idea. In an actual article verify the edition and supply the matching reference and BibTeX record.
    
    ## Derivation and interpretation
    
    **Weak:** The formula clearly shows that the average follows the trend.
    
    **Essay:** The average rose on a down day. The missing observation was the one that left the window.
    
    **Entry:** Consecutive windows of length $N$ share $N-1$ observations. Subtracting their sums cancels these observations, leaving
    
    $$
    y_t-y_{t-1}=\frac{x_t-x_{t-N}}{N}.
    $$
    
    The sign of the change therefore depends on the incoming and departing prices. A decline from 103 to 102 still raises a 20-sample average by 0.10 if the departing price was 100.
    
    ## Intuition and its boundary
    
    **Weak:** Smoothing gives the market inertia.
    
    **Essay:** A thermometer carried indoors takes time to agree with the room. The room need not be getting warmer.
    
    **Entry:** A first-order smoother behaves like a thermometer whose reading closes a fixed fraction of the remaining temperature difference at each observation. After a sudden change to a constant input, the output continues to move. This persistence belongs to the measuring process; it does not imply persistence in the input.
    
    ## Chart interpretation
    
    **Weak:** The longer average is smoother but a little slower.
    
    **Essay:** Price has completed its entire journey by the time the longer average takes its first quarter-point step.
    
    **Entry:** For the step from 100 to 110, the first affected values of the 10- and 40-sample averages are 101 and 100.25, respectively. Each new observation replaces one pre-step value. The averages reach 110 on the tenth and fortieth post-change observations, counting the first changed sample as one. Neither exceeds 110 because each output is a convex combination of the two levels.
    
    ## Questions and limitations
    
    **Weak:** An RSI above 70 signals that a reversal is imminent.
    
    **Essay:** The oscillator has reached the top of its scale. The price has made no such commitment.
    
    **Entry:** An RSI above 70 indicates that smoothed gains account for more than 70% of the sum of smoothed gains and losses, provided the denominator is positive and the ratio is evaluated. The reading does not determine the size of the next change. Multiplying both smoothed quantities by the same positive factor leaves the ratio unchanged outside the numerical guard, so histories with different magnitudes can produce the same reading.
    ## Write the input, not the generated layout
    
    The [working study template](../templates/study.json) compares three SMAs. A study object has `description`, optional `include`, `data`, optional `layout` and `indicators`. `data` and `indicators` are required after inheritance. Each file may include one parent, relative to itself. Nested objects merge, arrays are replaced by the nearer layer. No cycles. A relative CSV path is resolved first from the file supplying `data.file`, then the process working directory. Keep the former unambiguous.
    
    - Default include: `../../../shared/data/ant-settings.json` from an entry's `assets/`. This fixture describes ANT one-minute closing prices and volumes as `trade` records, including global and US sessions. The shared settings emit the last 2048 records with prior warmup, select 09:15–16:15 on 2026-12-11 in local clock time and mark session boundaries. Distinguish the visible selection from the full data window. Don't assume uninterrupted minutes or quote provenance beyond the fixture. Use `%H:%M` ticks for one day, a date plus time across days.
    - `data` accepts `file`, `type`, `delimiter` (usually `;`), `hasHeader`, `key`, `mnemonic`, `description`, `dataTimeZone`, `from`, `to`, `last`, `warmup`. `last` follows the date filters. `warmup: true` feeds earlier rows without emitting them. `layout.selection` only chooses the visible interval. `local` preserves clock labels; specify `UTC`, an offset or an IANA zone deliberately when needed. Never silently reinterpret exchange-local times as UTC instants.
    - CSV rows: `trade` = `time;price[;volume]`; `ohlcv`/`bar` = `time;open;high;low;close[;volume]`; `scalar` = `time;value`; `quote` = `time;askPrice;bidPrice[;askSize;bidSize]` (ask first). Use ordered timestamps, dot decimals, `YYYY-MM-DD` or `YYYY-MM-DD HH:MM:SS` as appropriate. Blank and `#`/`//` comment lines are ignored. For candles use actual OHLCV and an appropriate bar view. Do not inherit ANT selections or session annotations for unrelated data.
    - Each entry needs the factory `identifier`, optional `params` object, optional stable `key`, `pane` (`price`, `own`, `none`), `horizontals` and `outputs`. Use settings names from the factory, not constructor internals. Choose a compatible entity and component. Omit explicit component settings when the default is intended.
    - `outputs` maps zero-based **string** indexes to overrides. Check the metadata order before selecting. `enabled`, `key`, `mnemonic`, `pane`, `group`, `color`, `width`, `dash`, `interpolation`, `renderAs` (`line`/`lineArea` for scalars), `baseline`, `gradient`, `invertGradient` and `horizontals` control presentation. Put like units in the same `group` and different units in separate panes. For heatmap plus period, check the period axis really matches the scalar. Example:
    
    ```json
    {
      "identifier": "autoCorrelationPeriodogram",
      "params": { "source": "article", "minPeriod": 8, "maxPeriod": 48, "averagingLength": 3, "enhanceResolution": false },
      "outputs": {
        "0": { "group": "period", "gradient": ["#100b21", "#543387", "#db4771", "#ffc857"] },
        "1": { "group": "period", "color": "#ffffff", "width": 1, "interpolation": "linear" }
      }
    }
    ```
    
    - `layout` controls `width`, `widthMin`, `margin`, `axisLeft`, `axisRight`, `linearView`, `nav`, `crosshair`, `volumeInPricePane`, `volumeLogScale`, `timeTicksFormat`, `timeAnnotationFormat`, `pricePaneHeight`, `indicatorPaneHeight`, `heatmapPaneHeight`, `interpolation` and `selection`. Prefer linear joins; decorative splines can invent extrema. `indicatorPanes` patches generated panes by index. Pane `annotations`, `lines`, `bands`, `lineAreas` and `horizontals` append to generated overlays. For RSI levels try `"horizontals":[{"value":30,"color":"#999999"},{"value":70,"color":"#999999"}]`. Check the y-domain after adding references. Study existing shared `pricePane.annotations` for `zone-daily` and `vline-daily` examples. The local `heatmap-editor.html` can help choose a gradient.
    
    ## Run and inspect
    
    ```sh
    bash "$assets/run.sh"
    "$shared/make-study.sh" "$assets" s01
    ```
    
    The first command builds all numbered settings in the new template, the second only one. Older runners may require `(cd "$assets" && bash run.sh)` and may list each chart explicitly. Extend them without losing existing figures. The wrapper runs `istudy <settings.json> [output-prefix-or-dir]` then `node make-study.cjs data.json layout.json output.html`, cleaning only its temporary pair. For measurement or debugging keep the pair outside the checkout:
    
    ```sh
    scratch=$(mktemp -d)
    go/istudy "$assets/s01.json" "$scratch/check"
    node "$shared/make-study.cjs" "$scratch/check-data.json" "$scratch/check-layout.json" "$scratch/check.html"
    ```
    
    322:    case core.ExponentialMovingAverage:
    323-        if hasKey(b, "smoothingFactor") {
    324-            p := &exponentialmovingaverage.ExponentialMovingAverageSmoothingFactorParams{}
    325-            if err := unmarshal(b, p); err != nil {
    326-                return nil, err
    327-            }
    328-
    329-            return exponentialmovingaverage.NewExponentialMovingAverageSmoothingFactor(p)
    330-        }
    331-
    332-        p := exponentialmovingaverage.DefaultLengthParams()
    333-        if err := unmarshal(b, p); err != nil {
    334-            return nil, err
    335-        }
    336-
    337-        return exponentialmovingaverage.NewExponentialMovingAverageLength(p)
    338-
    339-    case core.Variance:
    340-        p := variance.DefaultParams()
    341-        if err := unmarshal(b, p); err != nil {
    342-            return nil, err
    343-        }
    344-
    345-        return variance.NewVariance(p)
    346-
    347-    case core.StandardDeviation:
    100:#chart-container svg .crosshair .wire { stroke: var(--crosshair); stroke-dasharray: 5,5; }
    646:      .attr('stroke', line.color).attr('stroke-dasharray', line.dash).attr('fill', 'none');
    914:  const baseDash = ann.dash || '';
    921:        specs.push({ tod, color: baseColor, width: baseWidth, dash: baseDash, size: baseSize, label: ann.label });
    930:          dash: entry.dash !== undefined ? entry.dash : baseDash,
    1016:    const dash = ann.dash || '';
    1024:          .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
    1035:          .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
    1049:            .attr('stroke', s.color).attr('stroke-width', s.width).attr('stroke-dasharray', s.dash).attr('fill', 'none');
    1147:            .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
    1167:            .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
    1181:            .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
    1222:    const dash = ann.dash || '';
    1231:          .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
    1263:          .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
    1370:            .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
    1670:      .attr('stroke-dasharray', h.dash || '').attr('fill', 'none');
    1679:      .attr('stroke', line.color).attr('stroke-width', line.width).attr('stroke-dasharray', line.dash)
    1966:      .attr('stroke-dasharray', h.dash || '').attr('fill', 'none');
    1975:      .attr('stroke', line.color).attr('stroke-width', line.width).attr('stroke-dasharray', line.dash)
    #!/usr/bin/env bash
    set -euo pipefail
    
    shared=$(cd "$(dirname "$0")" && pwd)
    assets=${1:?expected assets directory}
    name=${2:?expected settings basename}
    binary=${IFRES:-"$shared/../../../go/ifres"}
    tmp=$(mktemp -d)
    trap 'rm -f "$tmp/chart-data.json" "$tmp/chart-layout.json"; rmdir "$tmp"' EXIT
    "$binary" "$assets/$name.json" "$tmp/chart"
    node "$shared/make-fres.cjs" "$tmp/chart-data.json" "$tmp/chart-layout.json" "$assets/$name.html"
    15:// Given a constant smoothing percentage factor 0 < α ≤ 1, EMA is calculated by applying a constant
    16:// smoothing factor α to a difference of today's sample and yesterday's EMA value:
    24:// α may be expressed as a percentage, so a smoothing factor of 10% is equivalent to α = 0.1. A higher α
    44:    smoothingFactor float64
    61:// created using supplied parameters based on smoothing factor.
    70:func newExponentialMovingAverage(length int, alpha float64, firstIsAverage bool,
    106:    if math.IsNaN(alpha) {
    111:        alpha = two / float64(1+length)
    114:        if alpha < 0. || alpha > 1. {
    115:            return nil, fmt.Errorf(fmts, invalid, "smoothing factor should be in range [0, 1]")
    118:        if alpha < epsilon {
    119:            alpha = epsilon
    122:        length = int(math.Round(two/alpha)) - 1
    123:        mnemonic = fmt.Sprintf(fmtna, length, alpha, core.ComponentTripleMnemonic(bc, qc, tc))
    141:        smoothingFactor: alpha,
    186:        s.value += (temp - s.value) * s.smoothingFactor
    200:                s.value += (temp - s.value) * s.smoothingFactor
    {
      "spec_dir": "dist",
      "spec_files": ["**/*.spec.js"],
      "helpers": [],
      "stopSpecOnExpectationFailure": false,
      "random": false
    }
    -rwxr-xr-x 1 dev dev 438 Dec 29 21:21 notes/indicators/shared/make-fres.sh
    -rwxr-xr-x 1 dev dev 441 Dec 29 21:21 notes/indicators/shared/make-study.sh
    /home/dev/.codex/tmp/arg0-linux/codex-arg0KtgsAo/apply_patch
    ✓ • 0ms

## Activity

    Searched the web for Ehlers Cybernetic analysis for stocks futures 2004 chapter 13 super smoothers Wiley doi

## Activity

    Opened https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/

## Activity

    Opened https://www.wiley.com/en-us/shop/general-finance-investments/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728512

## Assistant

I verified the source variants. I’ll calculate the matched EMA and run the five ports’ focused tests.

## Activity

    $ python3 -B - <<'PY'
        from math import pi,exp,cos,sqrt,log10
        from cmath import exp as cexp,phase
        for period in [5,10,20,'SMA','EMA']:
            if isinstance(period,int):
                beta=sqrt(2)*pi/period
                radius=exp(-beta)
                second=2*radius*cos(beta)
                third=-radius**2
                first=1-second-third
                print(first,second,third)
                response=lambda angle: first/2*(1+cexp(-1j*angle))/(1-second*cexp(-1j*angle)-third*cexp(-2j*angle))
            elif period=='SMA':response=lambda angle: sum(cexp(-1j*angle*index) for index in range(5))/5
            else:response=lambda angle: alpha/(1-(1-alpha)*cexp(-1j*angle))
            low,high=0,pi
            for iteration in range(70):
                mid=(low+high)/2
                if abs(response(mid))**2>.5:low=mid
                else:high=mid
            if period==10:
                delta=1-cos(mid);alpha=sqrt(delta**2+2*delta)-delta;print('alpha',alpha,'delay',(1-alpha)/alpha)
            print(period,'half freq',mid/(2*pi),2*pi/mid,'db periods 2,4,5,8,10,16,20,32', [round(20*log10(abs(response(2*pi/tone))),5) for tone in (2,4,5,8,10,16,20,32)])
            print('delay at 10',-phase(response(pi/5))/(pi/5),'gain at 8',abs(response(pi/4)))
        PY
        sed -n '33,40p' notes/indicators/shared/skills/indicator-description/references/indicator-study.md; ls -l go/istudy; ls /tmp/AGENTS.md; mktemp -d /tmp/ss-study.XXXXXX; go version; zig version; rustc --version; (cd go && go test ./indicators/johnehlers/supersmoother); python3 -B -m unittest py.indicators.john_ehlers.super_smoother.test_super_smoother
    0.6505300112933857 0.5185889032297593 -0.16911891452314498
    5 half freq 0.18607377959213584 5.374212326916498 db periods 2,4,5,8,10,16,20,32 [-332.54098, -6.56449, -3.69919, -0.85795, -0.41392, -0.09853, -0.05339, -0.01674]
    delay at 10 0.8561016230202418 gain at 8 0.9059463556275915
    0.2531948016118099 1.1580458998309644 -0.4112407014427743
    alpha 0.45065543409703324 delay 1.2189902181112593
    10 half freq 0.09832664101873616 10.170183682054692 db periods 2,4,5,8,10,16,20,32 [-344.38754, -17.21418, -12.9873, -5.60639, -3.15956, -0.67353, -0.29942, -0.05524]
    delay at 10 2.0750377368622757 gain at 8 0.5244215568789611
    0.07903631910169373 1.5622441978663288 -0.6412805169680226
    20 half freq 0.04979346330190533 20.082957353997415 db periods 2,4,5,8,10,16,20,32 [-356.41641, -29.15189, -24.78176, -16.26627, -12.45367, -5.42412, -3.04641, -0.63075]
    delay at 10 3.334169957243739 gain at 8 0.15370440605928418
    SMA half freq 0.09015871508656297 11.091551149990131 db periods 2,4,5,8,10,16,20,32 [-13.9794, -13.9794, -326.0815, -6.32389, -3.77905, -1.38719, -0.87635, -0.33771]
    delay at 10 2.0 gain at 8 0.4828427124746191
    EMA half freq 0.0983266410187362 10.170183682054688 db periods 2,4,5,8,10,16,20,32 [-10.72607, -8.06848, -6.75606, -4.12378, -3.08178, -1.49773, -1.02014, -0.42949]
    delay at 10 0.8379184263919898 gain at 8 0.6220293987005794
    - `data` accepts `file`, `type`, `delimiter` (usually `;`), `hasHeader`, `key`, `mnemonic`, `description`, `dataTimeZone`, `from`, `to`, `last`, `warmup`. `last` follows the date filters. `warmup: true` feeds earlier rows without emitting them. `layout.selection` only chooses the visible interval. `local` preserves clock labels; specify `UTC`, an offset or an IANA zone deliberately when needed. Never silently reinterpret exchange-local times as UTC instants.
    - CSV rows: `trade` = `time;price[;volume]`; `ohlcv`/`bar` = `time;open;high;low;close[;volume]`; `scalar` = `time;value`; `quote` = `time;askPrice;bidPrice[;askSize;bidSize]` (ask first). Use ordered timestamps, dot decimals, `YYYY-MM-DD` or `YYYY-MM-DD HH:MM:SS` as appropriate. Blank and `#`/`//` comment lines are ignored. For candles use actual OHLCV and an appropriate bar view. Do not inherit ANT selections or session annotations for unrelated data.
    - Each entry needs the factory `identifier`, optional `params` object, optional stable `key`, `pane` (`price`, `own`, `none`), `horizontals` and `outputs`. Use settings names from the factory, not constructor internals. Choose a compatible entity and component. Omit explicit component settings when the default is intended.
    - `outputs` maps zero-based **string** indexes to overrides. Check the metadata order before selecting. `enabled`, `key`, `mnemonic`, `pane`, `group`, `color`, `width`, `dash`, `interpolation`, `renderAs` (`line`/`lineArea` for scalars), `baseline`, `gradient`, `invertGradient` and `horizontals` control presentation. Put like units in the same `group` and different units in separate panes. For heatmap plus period, check the period axis really matches the scalar. Example:
    
    ```json
    {
      "identifier": "autoCorrelationPeriodogram",
    -rwxr-xr-x 1 dev dev 9593043 Dec 29 21:11 go/istudy
    ls: cannot access '/tmp/AGENTS.md': No such file or directory
    /tmp/ss-study.3mki0Q
    go version go1.27.4 linux/amd64
    0.17.1
    rustc 1.100.1 (20ddd0171 2026-11-25)
    ok      zpano/indicators/johnehlers/supersmoother    0.003s
    .......
    ----------------------------------------------------------------------
    Ran 7 tests in 0.020s
    
    OK
    ✓ • 1.05s

## Activity

    $ cd zig && zig build test -Dtest-filter=SuperSmoother --summary failures
    error: checking cache failed: manifest_create ReadOnlyFileSystem
    ✗ (2) • 0ms

## Activity

    $ cd zig && zig build test -Dtest-filter=SuperSmoother --summary failures
    ✓ • 5.23s

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html

## Activity

    Searched the web for site:traders.com "Predictive And Successful Indicators" 2014 AmiBroker function SuperSmoother

## Activity

    Searched for 'Predictive' in https://store.traders.com/january2014.html

## Activity

    $ (cd rs && cargo test --lib 'john_ehlers::super_smoother' --quiet) & (cd ts && npm run build && node --loader ./loader.js node_modules/.bin/jasmine --config=jasmine.json dist/indicators/john-ehlers/super-smoother/super-smoother.spec.js) & wait
    warning: unused import: `BarComponent`
     --> src/indicators/igor_livshin/balance_of_power/balance_of_power.rs:2:78
      |
    2 | use crate::entities::bar_component::{component_value as bar_component_value, BarComponent, DEFAULT_BAR_COMPONENT};
      |                                                                              ^^^^^^^^^^^^
      |
      = note: `#[warn(unused_imports)]` (part of `#[warn(unused)]`) on by default
    
    warning: unused import: `QuoteComponent`
     --> src/indicators/igor_livshin/balance_of_power/balance_of_power.rs:4:82
      |
    4 | use crate::entities::quote_component::{component_value as quote_component_value, QuoteComponent, DEFAULT_QUOTE_COMPONENT};
      |                                                                                  ^^^^^^^^^^^^^^
    
    warning: unused import: `TradeComponent`
     --> src/indicators/igor_livshin/balance_of_power/balance_of_power.rs:7:82
      |
    7 | use crate::entities::trade_component::{component_value as trade_component_value, TradeComponent, DEFAULT_TRADE_COMPONENT};
      |                                                                                  ^^^^^^^^^^^^^^
    
    warning: unused import: `crate::entities::trade_component::TradeComponent`
       --> src/indicators/tim_tillson/t2_exponential_moving_average/t2_exponential_moving_average.rs:338:9
        |
    338 |     use crate::entities::trade_component::TradeComponent;
        |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    
    warning: unused import: `crate::entities::trade_component::TradeComponent`
       --> src/indicators/tim_tillson/t3_exponential_moving_average/t3_exponential_moving_average.rs:395:9
        |
    395 |     use crate::entities::trade_component::TradeComponent;
        |         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
    
    warning: unreachable pattern
        --> src/indicators/factory/factory.rs:5926:9
         |
    5926 |         _ => Err(format!("unsupported indicator: {:?}", identifier)),
         |         ^ no value can reach this
         |
    note: multiple earlier patterns match some of the same values
        --> src/indicators/factory/factory.rs:5926:9
         |
     581 |         Identifier::SimpleMovingAverage => {
         |         ------------------------------- matches some of the same values
    ...
     589 |         Identifier::WeightedMovingAverage => {
         |         --------------------------------- matches some of the same values
    ...
     597 |         Identifier::TriangularMovingAverage => {
         |         ----------------------------------- matches some of the same values
    ...
     605 |         Identifier::ExponentialMovingAverage => {
         |         ------------------------------------ matches some of the same values
    ...
    5926 |         _ => Err(format!("unsupported indicator: {:?}", identifier)),
         |         ^ ...and 209 other patterns collectively make this unreachable
         = note: `#[warn(unreachable_patterns)]` (part of `#[warn(unused)]`) on by default
    
    warning: unused variable: `act`
       --> src/indicators/patrick_mulloy/double_exponential_moving_average/double_exponential_moving_average.rs:299:13
        |
    299 |         let act = dema.update(input[lprimed]); // index 2
        |             ^^^ help: if this is intentional, prefix it with an underscore: `_act`
        |
        = note: `#[warn(unused_variables)]` (part of `#[warn(unused)]`) on by default
    
    warning: unused variable: `tolerance`
       --> src/indicators/welles_wilder/relative_strength_index/relative_strength_index.rs:237:13
        |
    237 |         let tolerance = 0.5;
        |             ^^^^^^^^^ help: if this is intentional, prefix it with an underscore: `_tolerance`
    
    warning: variable does not need to be mutable
       --> src/indicators/welles_wilder/parabolic_stop_and_reverse/parabolic_stop_and_reverse.rs:104:13
        |
    104 |         let mut af_max_long = if p.acceleration_max_long == 0.0 { DEFAULT_ACCELERATION_MAX } else { p.acceleration_max_long };
        |             ----^^^^^^^^^^^
        |             |
        |             help: remove this `mut`
        |
        = note: `#[warn(unused_mut)]` (part of `#[warn(unused)]`) on by default
    
    warning: variable does not need to be mutable
       --> src/indicators/welles_wilder/parabolic_stop_and_reverse/parabolic_stop_and_reverse.rs:107:13
        |
    107 |         let mut af_max_short = if p.acceleration_max_short == 0.0 { DEFAULT_ACCELERATION_MAX } else { p.acceleration_max_short };
        |             ----^^^^^^^^^^^^
        |             |
        |             help: remove this `mut`
    
    warning: variable does not need to be mutable
       --> src/indicators/john_ehlers/hilbert_transformer/homodyne_discriminator_unrolled.rs:174:13
        |
    174 |         let mut value: f64;
        |             ----^^^^^
        |             |
        |             help: remove this `mut`
    
    warning: constant `FD2_360` is never used
       --> src/daycounting/daycounting.rs:435:11
        |
    435 |     const FD2_360: f64 = 0.2 / 360.0;
        |           ^^^^^^^
        |
        = note: `#[warn(dead_code)]` (part of `#[warn(unused)]`) on by default
    
    warning: constant `FD2_365` is never used
       --> src/daycounting/daycounting.rs:436:11
        |
    436 |     const FD2_365: f64 = 0.2 / 365.0;
        |           ^^^^^^^
    
    warning: constant `FD2_366` is never used
       --> src/daycounting/daycounting.rs:437:11
        |
    437 |     const FD2_366: f64 = 0.2 / 366.0;
        |           ^^^^^^^
    
    warning: field `period` is never read
       --> src/indicators/custom/maximum_entropy_spectrum/maximum_entropy_spectrum.rs:115:5
        |
    104 | struct Estimator {
        |        --------- field in this struct
    ...
    115 |     period: Vec<f64>,
        |     ^^^^^^
    
    warning: field `param_fractal` is never read
       --> src/indicators/mark_jurik/jurik_composite_fractal_behavior_index/jurik_composite_fractal_behavior_index.rs:192:5
        |
    190 | pub struct JurikCompositeFractalBehaviorIndex {
        |            ---------------------------------- field in this struct
    191 |     primed: bool,
    192 |     param_fractal: usize,
        |     ^^^^^^^^^^^^^
        |
        = note: `JurikCompositeFractalBehaviorIndex` has a derived impl for the trait `Debug`, but this is intentionally ignored during dead code analysis
    
    warning: field `max_lookback` is never read
      --> src/indicators/mark_jurik/jurik_wavelet_sampler/jurik_wavelet_sampler.rs:79:5
       |
    76 | pub struct JurikWaveletSampler {
       |            ------------------- field in this struct
    ...
    79 |     max_lookback: usize,
       |     ^^^^^^^^^^^^
       |
       = note: `JurikWaveletSampler` has a derived impl for the trait `Debug`, but this is intentionally ignored during dead code analysis
    
    warning: field `param_depth` is never read
       --> src/indicators/mark_jurik/jurik_zero_lag_velocity/jurik_zero_lag_velocity.rs:338:5
        |
    336 | pub struct JurikZeroLagVelocity {
        |            -------------------- field in this struct
    337 |     primed: bool,
    338 |     param_depth: usize,
        |     ^^^^^^^^^^^
        |
        = note: `JurikZeroLagVelocity` has a derived impl for the trait `Debug`, but this is intentionally ignored during dead code analysis
    
    warning: field `alpha_fastest` is never read
      --> src/indicators/perry_kaufman/kaufman_adaptive_moving_average/kaufman_adaptive_moving_average.rs:69:5
       |
    63 | pub struct KaufmanAdaptiveMovingAverage {
       |            ---------------------------- field in this struct
    ...
    69 |     alpha_fastest: f64,
       |     ^^^^^^^^^^^^^
    
    warning: field `max_lag` is never read
      --> src/indicators/john_ehlers/auto_correlation_indicator/auto_correlation_indicator.rs:63:5
       |
    61 | struct Estimator {
       |        --------- field in this struct
    62 |     min_lag: i32,
    63 |     max_lag: i32,
       |     ^^^^^^^
       |
       = note: `Estimator` has a derived impl for the trait `Debug`, but this is intentionally ignored during dead code analysis
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/corona_signal_to_noise_ratio/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/john_ehlers/corona_swing_position/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/john_ehlers/corona_swing_position/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/corona_swing_position/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/john_ehlers/corona_trend_vigor/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/john_ehlers/corona_trend_vigor/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/corona_trend_vigor/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: field `signal_lag` is never read
       --> src/indicators/john_ehlers/cyber_cycle/cyber_cycle.rs:100:5
        |
     97 | pub struct CyberCycle {
        |            ---------- field in this struct
    ...
    100 |     signal_lag: i64,
        |     ^^^^^^^^^^
    
    warning: field `sl_plus_3ht` is never read
      --> src/indicators/john_ehlers/hilbert_transformer/homodyne_discriminator.rs:18:5
       |
     6 | pub struct HomodyneDiscriminatorEstimator {
       |            ------------------------------ field in this struct
    ...
    18 |     sl_plus_3ht: usize,
       |     ^^^^^^^^^^^
       |
       = note: `HomodyneDiscriminatorEstimator` has a derived impl for the trait `Debug`, but this is intentionally ignored during dead code analysis
    
    warning: field `sl_plus_2ht` is never read
      --> src/indicators/john_ehlers/hilbert_transformer/phase_accumulator.rs:14:5
       |
     4 | pub struct PhaseAccumulatorEstimator {
       |            ------------------------- field in this struct
    ...
    14 |     sl_plus_2ht: usize,
       |     ^^^^^^^^^^^
       |
       = note: `PhaseAccumulatorEstimator` has a derived impl for the trait `Debug`, but this is intentionally ignored during dead code analysis
    
    warning: field `sl_plus_3ht_min1` is never read
      --> src/indicators/john_ehlers/hilbert_transformer/dual_differentiator.rs:17:5
       |
     6 | pub struct DualDifferentiatorEstimator {
       |            --------------------------- field in this struct
    ...
    17 |     sl_plus_3ht_min1: usize,
       |     ^^^^^^^^^^^^^^^^
       |
       = note: `DualDifferentiatorEstimator` has a derived impl for the trait `Debug`, but this is intentionally ignored during dead code analysis
    
    warning: function `test_high` is never used
      --> src/indicators/john_ehlers/zero_lag_error_correcting_exponential_moving_average/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/john_ehlers/zero_lag_error_correcting_exponential_moving_average/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/zero_lag_error_correcting_exponential_moving_average/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: field `input_length_min1` is never read
      --> src/indicators/john_ehlers/hilbert_transformer_instantaneous_trend_line/hilbert_transformer_instantaneous_trend_line.rs:88:5
       |
    68 | pub struct HilbertTransformerInstantaneousTrendLine {
       |            ---------------------------------------- field in this struct
    ...
    88 |     input_length_min1: usize,
       |     ^^^^^^^^^^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/truncated_bandpass_filter/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/john_ehlers/fourier_series_analysis/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/john_ehlers/fourier_series_analysis/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/fourier_series_analysis/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/john_ehlers/fisher_adaptive_relative_strength_index/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/john_ehlers/fisher_adaptive_relative_strength_index/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/fisher_adaptive_relative_strength_index/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_input` is never used
     --> src/indicators/john_ehlers/swami_market_mode/testdata.rs:3:12
      |
    3 |     pub fn test_input() -> Vec<f64> {
      |            ^^^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/swami_market_mode/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/john_ehlers/swami_swing_wave/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/john_ehlers/swami_swing_wave/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/john_ehlers/swami_swing_wave/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/annual_cycle_pattern_decoder/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/annual_cycle_pattern_decoder/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/annual_cycle_pattern_decoder/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/bartels_periodicity_score/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/bartels_periodicity_score/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/bartels_periodicity_score/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/complete_cycle_scanner/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/complete_cycle_scanner/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/complete_cycle_scanner/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/composite_cycle/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/composite_cycle/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/composite_cycle/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/cycle_phase_score/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/cycle_phase_score/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/cycle_phase_score/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/cycle_polarity/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/cycle_polarity/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/cycle_polarity/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/cycle_strength/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/cycle_strength/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/cycle_strength/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/cycle_swing_momentum/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/cycle_swing_momentum/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/cycle_swing_momentum/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/cyclic_smoothed_relative_strength_index/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/cyclic_smoothed_relative_strength_index/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/cyclic_smoothed_relative_strength_index/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/detrended_rhythm_oscillators/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/detrended_rhythm_oscillators/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/detrended_rhythm_oscillators/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/dominant_market_vibration/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/dominant_market_vibration/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/dominant_market_vibration/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/dynamic_cycle_explorer/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/dynamic_cycle_explorer/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/dynamic_cycle_explorer/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/goertzel_cycle_spectrum/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/goertzel_cycle_spectrum/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/goertzel_cycle_spectrum/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/harmonic_energy_superposition_wave/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/harmonic_energy_superposition_wave/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/harmonic_energy_superposition_wave/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/hodrick_prescott_smoothing_and_detrending/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/hodrick_prescott_smoothing_and_detrending/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/hodrick_prescott_smoothing_and_detrending/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/metonic_relative_strength_index/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/metonic_relative_strength_index/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/metonic_relative_strength_index/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: fields `bar_func`, `quote_func`, and `trade_func` are never read
      --> src/indicators/lars_von_thienen/metonic_sentiment_index/metonic_sentiment_index.rs:57:5
       |
    55 | pub struct MetonicSentimentIndex {
       |            --------------------- fields in this struct
    56 |     engine: Engine,
    57 |     bar_func: fn(&Bar) -> f64,
       |     ^^^^^^^^
    58 |     quote_func: fn(&Quote) -> f64,
       |     ^^^^^^^^^^
    59 |     trade_func: fn(&Trade) -> f64,
       |     ^^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/metonic_sentiment_index/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/metonic_sentiment_index/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: fields `bar_func`, `quote_func`, and `trade_func` are never read
      --> src/indicators/lars_von_thienen/metonic_williams_percent_r/metonic_williams_percent_r.rs:52:5
       |
    50 | pub struct MetonicWilliamsPercentR {
       |            ----------------------- fields in this struct
    51 |     engine: Engine,
    52 |     bar_func: fn(&Bar) -> f64,
       |     ^^^^^^^^
    53 |     quote_func: fn(&Quote) -> f64,
       |     ^^^^^^^^^^
    54 |     trade_func: fn(&Trade) -> f64,
       |     ^^^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/metonic_williams_percent_r/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/phasing_oscillator/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/phasing_oscillator/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/phasing_oscillator/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_high` is never used
      --> src/indicators/lars_von_thienen/zero_lag_exponential_moving_average/testdata.rs:34:12
       |
    34 |     pub fn test_high() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: function `test_low` is never used
      --> src/indicators/lars_von_thienen/zero_lag_exponential_moving_average/testdata.rs:65:12
       |
    65 |     pub fn test_low() -> Vec<f64> {
       |            ^^^^^^^^
    
    warning: function `test_open` is never used
      --> src/indicators/lars_von_thienen/zero_lag_exponential_moving_average/testdata.rs:96:12
       |
    96 |     pub fn test_open() -> Vec<f64> {
       |            ^^^^^^^^^
    
    warning: methods `mu_near_value`, `mu_direction_raw`, `mu_bullish`, and `mu_bearish` are never used
       --> src/candlestick_patterns/candlestick_patterns.rs:267:19
        |
    117 | impl CandlestickPatterns {
        | ------------------------ methods in this implementation
    ...
    267 |     pub(crate) fn mu_near_value(&self, value: f64, target: f64, cs: &CriterionState, shift: usize) -> f64 {
        |                   ^^^^^^^^^^^^^
    ...
    289 |     pub(crate) fn mu_direction_raw(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^^^^^^^
    ...
    295 |     pub(crate) fn mu_bullish(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^
    ...
    301 |     pub(crate) fn mu_bearish(&self, o: f64, c: f64, shift: usize) -> f64 {
        |                   ^^^^^^^^^^
    
    
    running 5 tests
    .....
    test result: ok. 5 passed; 0 failed; 0 ignored; 0 measured; 2423 filtered out; finished in 0.03s
    
    npm notice run @zpano/ts@1.0.0 build
    npm notice run tsc
    (node:4) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    Started
    ......
    
    
    6 specs, 0 failures
    Finished in 0.049 seconds
    ✓ • 1m 02s

## Assistant

SS(10) and the matched EMA reach half power at 10.17 samples. I’ll use that setting in the comparison chart.

## Activity

    $ assets=notes/indicators/john-ehlers/super-smoother/assets; skill=notes/indicators/shared/skills/indicator-description; { echo '*** Begin Patch'; echo "*** Add File: $assets/run.sh"; sed 's/^/+/' "$skill/templates/run.sh"; echo "*** Add File: $assets/step-up.json"; sed 's/^/+/' "$skill/recipes/step-up.json"; echo '*** End Patch'; } | apply_patch
        node "$skill/scripts/generate-synthetic.cjs" "$assets/step-up.json" "$assets/step-up.csv"; sed -n '1p;113p;128p;129p;185p;$p' "$assets/step-up.csv"; cat notes/indicators/shared/skills/indicator-description/templates/frequency-response.json; rg -n 'type.*[Dd]ash|Dash ' go/cmd/istudy | head; ls -l go/ifres
    Success. Updated the following files:
    A notes/indicators/john-ehlers/super-smoother/assets/run.sh
    A notes/indicators/john-ehlers/super-smoother/assets/step-up.json
    notes/indicators/john-ehlers/super-smoother/assets/step-up.csv: Step (scalar, 384 samples, day1), step(100[128] ➜ 110[256])
    # Step (scalar, 384 samples, day1)
    2025-06-04;100
    2025-06-25;100
    2025-06-26;100
    2025-09-12;110
    2026-06-23;110
    {
        "description": "SMA: smoothing and phase at three window lengths",
        "signalLength": 1024,
        "indicators": [
            { "key": "sma-10", "identifier": "simpleMovingAverage", "params": { "length": 10 } },
            { "key": "sma-20", "identifier": "simpleMovingAverage", "params": { "length": 20 } },
            { "key": "sma-40", "identifier": "simpleMovingAverage", "params": { "length": 40 } }
        ],
        "layout": {
            "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
            "interpolation": "linear", "legend": true,
            "lines": [
                { "series": "sma-10", "color": "#ffb74d" },
                { "series": "sma-20", "color": "#81c784" },
                { "series": "sma-40", "color": "#ce93d8" }
            ],
            "charts": [
                { "title": "Amplitude relative to the first bin", "yMode": "amplitudeDb", "minDb": -65, "maxDb": 5 },
                { "title": "Wrapped phase (ignore response nulls)", "yMode": "phaseDeg", "minDeg": -180, "maxDeg": 180 }
            ]
        }
    }
    go/cmd/istudy/study.go:112:    Dash           string           `json:"dash"`
    go/cmd/istudy/study.go:123:    Dash  string  `json:"dash,omitempty"`
    go/cmd/istudy/study.go:279:    Dash          string  `json:"dash,omitempty"`
    go/cmd/istudy/study.go:310:    Dash   string  `json:"dash,omitempty"`
    -rwxr-xr-x 1 dev dev 8583204 Dec 29 21:48 go/ifres
    ✓ • 0ms

## Activity

    $ assets=notes/indicators/john-ehlers/super-smoother/assets; rg -v '^#|^$' "$assets/step-up.csv" | sed -n '117p;128p;129p;175p'; head -7 "$assets/step-up.csv"; rg -n 'vline|type === .vertical|lineColor|linearView' notes/indicators/shared/indicator-study.html | head -20; rg -n 'legend|dash' notes/indicators/shared/indicator-fres.html | head -20; cat ../znote/inputs/john-ehlers/2004-cybernetic-analysis-for-stocks-and-futures/toc.md | head -22
    2025-06-13;100
    2025-06-30;100
    2025-07-01;110
    2025-09-03;110
    # Step (scalar, 384 samples, day1)
    # step(100[128] ➜ 110[256])
    # time;value
    2025-01-02;100
    2025-01-03;100
    2025-01-06;100
    2025-01-07;100
    342:let linearViewMode = 'candlesticks';
    710:const DRAGGABLE_ANNOTATION_TYPES = new Set(['hline', 'vline', 'text', 'arrow', 'line', 'zone']);
    1031:      case 'vline': {
    1042:      case 'vline-daily': {
    1175:      case 'vline-multi': {
    1258:      case 'vline': {
    2268:    if (val === linearViewMode) opt.selected = true;
    2439:    svg, linearViewMode, isVolume, isCrosshair, id, onDragEnd);
    2827:  if (cfg && cfg.linearView) return cfg.linearView;
    2836:  linearViewMode = defaultLinearViewForKind(kind, cfg);
    2837:  isCandlestick = linearViewMode === 'candlesticks';
    3090:  linearViewMode = this.checked ? 'candlesticks' : 'bars';
    3095:  linearViewMode = this.value;
    18:  --label: #444444; --legend: #333333; --subfigure: #1a1a1a; --coords: #1a1a1a;
    27:  --label: #cccccc; --legend: #d0d0d0; --subfigure: #e0e0e0; --coords: #e0e0e0;
    36:  --label: #000000; --legend: #000000; --subfigure: #000000; --coords: #000000;
    44:body.drag-over { outline: 2px dashed var(--axis); outline-offset: -4px; }
    83:#chart-container svg .legend text { fill: var(--legend); font-size: 12px; cursor: pointer; }
    84:#chart-container svg .legend .legend-item { cursor: pointer; }
    88:#chart-container svg .crosshair .wire { fill: none; stroke: var(--crosshair); stroke-dasharray: 4,4; stroke-width: 1; pointer-events: none; }
    366:  'columns', 'gap', 'margin', 'palette', 'grid', 'crosshair', 'legend', 'legendMarker',
    378:  '--label', '--legend', '--subfigure', '--coords',
    513:      dash: MONO_DASHES[index % MONO_DASHES.length]
    517:    return { color: paletteSpec[index % paletteSpec.length], dash: '' };
    522:    return { color: arr[index % arr.length], dash: '' };
    527:    return { color: interp(t), dash: '' };
    529:  return { color: DEFAULT_PALETTE[index % DEFAULT_PALETTE.length], dash: '' };
    697:      dash: typeof entry.dash === 'string' ? entry.dash : null,
    734:        dash: '4,3',
    744:        dash: item.dash !== undefined ? String(item.dash) : '4,3',
    847:      let strokeDash = ov.dash !== undefined ? String(ov.dash) : (entry.dash !== null && !isPrint ? entry.dash : pal.dash);
    850:        if (ov.dash === undefined) strokeDash = pal.dash;
    861:        dash: strokeDash,
    # Cybernetic Analysis for Stocks and Futures: Cutting-Edge DSP Technology to Improve Your Trading
    
    ![Cover](assets/cover.jpg)
    
    **Author:** John F. Ehlers
    
    **Year:** 2004
    
    ## BibTeX
    
    ```bibtex
    @Book{ehlers2004cybernetic,
      author    = {Ehlers, John F.},
      title     = {Cybernetic Analysis for Stocks and Futures: Cutting-Edge DSP Technology to Improve Your Trading},
      publisher = {Wiley},
      year      = {2004},
      series    = {Wiley Trading},
      isbn      = {9780471463078},
    }
    ```
    
    ## Chapters
    ✓ • 0ms

## Activity

    $ sed -n '1029,1041p' notes/indicators/shared/indicator-study.html; cat notes/indicators/shared/skills/indicator-description/references/frequency-response.md | head -13; rg -n 'e[xX]ponentialMovingAverage\s+=' go/indicators/core/identifier.go; ls -l /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/cli.js
            break;
          }
          case 'vline': {
            const x = timeScale(ann.time);
            if (x === undefined || isNaN(x)) break;
            group.append('line').attr('x1', x).attr('y1', 0).attr('x2', x).attr('y2', contentHeight)
              .attr('stroke', color).attr('stroke-width', width).attr('stroke-dasharray', dash).attr('fill', 'none');
            if (ann.label) {
              group.append('text').attr('x', x + 3).attr('y', fontSize + 2)
                .attr('text-anchor', 'start').attr('font-size', fontSize).attr('fill', color).text(ann.label);
            }
            break;
          }
    # Frequency response: choose a question before an axis
    
    Use this for a fixed, causal, linear time-invariant scalar filter. A spectrum **of the input** is a different thing from the response **of the instrument**. Do not run a periodogram through `ifres` to explain its heatmap. For a nonlinear, adaptive or bounded transformation use matched sinusoids at several amplitudes, offsets and states in `istudy`. If showing an impulse experiment at all, identify its exact stimulus and initial conditions; do not present it as a general transfer function.
    
    ## Decide which response can be defined
    
    Always include a chart comparing parameter settings, or stimuli for a parameter-free method. For a fixed LTI channel derive the transfer function from its difference equation with zero initial state, identify the relevant passband, zeros and delay, and compare the predicted features with the computed bins. If only a substage is linear, label it separately; its gain does not describe the whole indicator. For a linear multi-input system specify which channel is driven and which are held fixed. Use matched periodic studies when the tool cannot isolate that channel.
    
    Explain at least one feature in terms of the operation. In a trailing mean, equally spaced phases spanning a full cycle sum to zero. Two samples half a cycle apart cancel by opposition; the more general explanation is closure of the vector polygon. A zero in the filter response does not imply that the input lacks that cycle. Connect the same window's slower step response to the longer averaging interval.
    
    ## Empirical alternative for nonlinear or time-varying methods
    
    Use [synthetic data](synthetic-data.md) and `sNN` studies, not `frNN`. Label the result **response to specified periodic inputs**, not an invariant gain or phase curve.
    717:    exponentialMovingAverage       = "exponentialMovingAverage"
    -rwxr-xr-x 1 dev dev 698 Jul 15 17:59 /home/dev/.npm/_npx/e41f203b7505f1fb/node_modules/playwright/cli.js
    ✓ • 0ms

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: notes/indicators/john-ehlers/super-smoother/assets/s01.json
        +{
        +    "description": "Super Smoother: three critical periods on ANT one-minute prices",
        +    "include": "../../../shared/data/ant-settings.json",
        +    "layout": {
        +        "linearView": "line", "interpolation": "linear", "timeTicksFormat": "%H:%M",
        +        "pricePaneHeight": 430, "volumeInPricePane": false
        +    },
        +    "indicators": [
        +        { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 5 }, "outputs": { "0": { "color": "#ffb74d", "width": 1.8, "dash": "5,2" } } },
        +        { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 10 }, "outputs": { "0": { "color": "#81c784", "width": 2.2 } } },
        +        { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 }, "outputs": { "0": { "color": "#ce93d8", "width": 2, "dash": "10,3" } } }
        +    ]
        +}
        *** Add File: notes/indicators/john-ehlers/super-smoother/assets/s02.json
        +{
        +    "description": "Super Smoother: a single change of level at sample 128",
        +    "data": { "file": "./step-up.csv", "type": "scalar", "key": "step", "mnemonic": "100 to 110", "delimiter": ";", "hasHeader": false },
        +    "layout": {
        +        "nav": true, "linearView": "line", "volumeInPricePane": false, "interpolation": "linear",
        +        "pricePaneHeight": 410, "margin": { "right": 36 }, "timeTicksFormat": "%b %d",
        +        "selection": { "from": "2025-06-13", "to": "2025-09-03" },
        +        "pricePane": { "annotations": [ { "type": "vline", "time": "2025-07-01", "color": "#adc1d4", "dash": "3,4", "width": 1.5 } ] }
        +    },
        +    "indicators": [
        +        { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 5 }, "outputs": { "0": { "color": "#ffb74d", "width": 1.8, "dash": "5,2" } } },
        +        { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 10 }, "outputs": { "0": { "color": "#81c784", "width": 2.2 } } },
        +        { "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 }, "outputs": { "0": { "color": "#ce93d8", "width": 2, "dash": "10,3" } } }
        +    ]
        +}
        *** Add File: notes/indicators/john-ehlers/super-smoother/assets/fr01.json
        +{
        +    "description": "Super Smoother: attenuation and phase by critical period",
        +    "signalLength": 1024,
        +    "indicators": [
        +        { "key": "ss-5", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 5 } },
        +        { "key": "ss-10", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 10 } },
        +        { "key": "ss-20", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 20 } }
        +    ],
        +    "layout": {
        +        "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
        +        "interpolation": "linear", "legend": "shared",
        +        "lines": [
        +            { "series": "ss-5", "color": "#ffb74d", "width": 2, "dash": "5,2" },
        +            { "series": "ss-10", "color": "#81c784", "width": 2.2 },
        +            { "series": "ss-20", "color": "#ce93d8", "width": 2, "dash": "10,3" }
        +        ],
        +        "charts": [
        +            { "title": "Amplitude relative to the first bin", "yMode": "amplitudeDb", "minDb": -95, "maxDb": 5 },
        +            { "title": "Wrapped phase", "yMode": "phaseDeg", "minDeg": -180, "maxDeg": 180 }
        +        ]
        +    }
        +}
        *** Add File: notes/indicators/john-ehlers/super-smoother/assets/fr02.json
        +{
        +    "description": "SS(10), five-sample mean and exponential average matched to SS(10) at half power",
        +    "signalLength": 1024,
        +    "indicators": [
        +        { "key": "ss-10", "identifier": "superSmoother", "params": { "shortestCyclePeriod": 10 } },
        +        { "key": "sma-5", "identifier": "simpleMovingAverage", "params": { "length": 5 } },
        +        { "key": "ema", "identifier": "exponentialMovingAverage", "params": { "smoothingFactor": 0.45065543409703324 } }
        +    ],
        +    "layout": {
        +        "xMode": "period", "xScale": "log", "minPeriod": 2, "maxPeriod": 256,
        +        "interpolation": "linear", "legend": "shared",
        +        "lines": [
        +            { "series": "ss-10", "color": "#81c784", "width": 2.2 },
        +            { "series": "sma-5", "color": "#64b5f6", "width": 2, "dash": "5,2" },
        +            { "series": "ema", "color": "#ff8a80", "width": 2, "dash": "10,3", "mnemonic": "EMA (α = 0.450655)" }
        +        ],
        +        "charts": [
        +            { "title": "Amplitude relative to the first bin", "yMode": "amplitudeDb", "minDb": -95, "maxDb": 5 },
        +            { "title": "Wrapped phase (undefined at nulls)", "yMode": "phaseDeg", "minDeg": -180, "maxDeg": 180 }
        +        ]
        +    }
        +}
        *** End Patch
        PATCH
        assets=notes/indicators/john-ehlers/super-smoother/assets; scratch=/tmp/ss-study.3mki0Q; for name in s01 s02; do go/istudy "$assets/$name.json" "$scratch/$name"; done; for name in fr01 fr02; do go/ifres "$assets/$name.json" "$scratch/$name"; sed 's/"signalLength": 1024/"signalLength": 2048/' "$assets/$name.json" | { echo '*** Begin Patch'; echo "*** Add File: $scratch/$name-long.json"; sed 's/^/+/'; echo '*** End Patch'; } | apply_patch; go/ifres "$scratch/$name-long.json" "$scratch/$name-long"; done; cd "$assets/.." && NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    Success. Updated the following files:
    A notes/indicators/john-ehlers/super-smoother/assets/s01.json
    A notes/indicators/john-ehlers/super-smoother/assets/s02.json
    A notes/indicators/john-ehlers/super-smoother/assets/fr01.json
    A notes/indicators/john-ehlers/super-smoother/assets/fr02.json
    wrote /tmp/ss-study.3mki0Q/s01-data.json and /tmp/ss-study.3mki0Q/s01-layout.json
    wrote /tmp/ss-study.3mki0Q/s02-data.json and /tmp/ss-study.3mki0Q/s02-layout.json
    Success. Updated the following files:
    A /tmp/ss-study.3mki0Q/fr01-long.json
    Success. Updated the following files:
    A /tmp/ss-study.3mki0Q/fr02-long.json
    wrote /tmp/tmp.rYERnQe1Mj/chart-data.json and /tmp/tmp.rYERnQe1Mj/chart-layout.json
    wrote /tmp/tmp.YT4ywCm6aX/chart-data.json and /tmp/tmp.YT4ywCm6aX/chart-layout.json
    browserType.launch: Target page, context or browser has been closed
    Browser logs:
    
    <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-AximW2 --remote-debugging-pipe --no-startup-window
    <launched> pid=153
    [pid=153][err] [1230/212611.715388:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
    Call log:
      - <launching> /home/dev/.cache/ms-playwright/chromium_headless_shell-1228/chrome-headless-shell-linux64/chrome-headless-shell --disable-field-trial-config --disable-background-networking --disable-background-timer-throttling --disable-backgrounding-occluded-windows --disable-back-forward-cache --disable-breakpad --disable-client-side-phishing-detection --disable-component-extensions-with-background-pages --disable-component-update --no-default-browser-check --disable-default-apps --disable-dev-shm-usage --disable-edgeupdater --disable-extensions --disable-features=AvoidUnnecessaryBeforeUnloadCheckSync,BoundaryEventDispatchTracksNodeRemoval,DestroyProfileOnBrowserClose,DialMediaRouteProvider,GlobalMediaControls,HttpsUpgrades,LensOverlay,MediaRouter,PaintHolding,ThirdPartyStoragePartitioning,Translate,AutoDeElevate,RenderDocument,OptimizationHints,msForceBrowserSignIn,msEdgeUpdateLaunchServicesPreferredVersion --enable-features=CDPScreenshotNewSurface --allow-pre-commit-input --disable-hang-monitor --disable-ipc-flooding-protection --disable-popup-blocking --disable-prompt-on-repost --disable-renderer-backgrounding --force-color-profile=srgb --metrics-recording-only --no-first-run --password-store=basic --use-mock-keychain --no-service-autorun --export-tagged-pdf --disable-search-engine-choice-screen --unsafely-disable-devtools-self-xss-warnings --edge-skip-compat-layer-relaunch --disable-infobars --disable-search-engine-choice-screen --disable-sync --enable-unsafe-swiftshader --headless --hide-scrollbars --mute-audio --blink-settings=primaryHoverType=2,availableHoverTypes=2,primaryPointerType=4,availablePointerTypes=4 --no-sandbox --user-data-dir=/tmp/playwright_chromiumdev_profile-AximW2 --remote-debugging-pipe --no-startup-window
      - <launched> pid=153
      - [pid=153][err] [1230/212611.715388:FATAL:content/browser/sandbox_host_linux.cc:41] Check failed: . shutdown: Operation not permitted (1)
      - [pid=153] <gracefully close start>
      - [pid=153] <kill>
      - [pid=153] <will force kill>
      - [pid=153] <process did exit: exitCode=null, signal=SIGTRAP>
      - [pid=153] starting temporary directories cleanup
      - [pid=153] finished temporary directories cleanup
      - [pid=153] <gracefully close end>
    
    Check Playwright and Chromium, or use Save SVG in the viewer.
    ✗ (1) • 653ms

## Activity

    $ cd notes/indicators/john-ehlers/super-smoother && NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules bash assets/run.sh --svg
    wrote /tmp/tmp.MPmX51zmh2/chart-data.json and /tmp/tmp.MPmX51zmh2/chart-layout.json
    wrote /tmp/tmp.wpbWWdiQbg/chart-data.json and /tmp/tmp.wpbWWdiQbg/chart-layout.json
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/super-smoother/assets/s01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/super-smoother/assets/s02.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/super-smoother/assets/fr01.svg
    /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/super-smoother/assets/fr02.svg
    ✓ • 1.70s

## Activity

    $ cd /tmp/ss-study.3mki0Q; ls -lh; head -c 430 s01-data.json; head -c 260 fr02-data.json; cat s02-layout.json | head -c 1750; node - <<'JS'
        for(const key of ['s01','s02','fr02']){const chart = require('./'+key+'-data.json');for (const [name,value] of Object.entries(chart))console.log(name,Array.isArray(value)?[value.length,value[0]]:Object.keys(value).slice(0,10));}
        JS
        which convert rsvg-convert; python3 -c 'import cairosvg'
    total 2.1M
    -rw-r--r-- 1 dev dev 183K Dec 30 21:26 fr01-data.json
    -rw-r--r-- 1 dev dev  639 Dec 30 21:26 fr01-layout.json
    -rw-r--r-- 1 dev dev 365K Dec 30 21:26 fr01-long-data.json
    -rw-r--r-- 1 dev dev  639 Dec 30 21:26 fr01-long-layout.json
    -rw-r--r-- 1 dev dev 1.1K Dec 30 21:26 fr01-long.json
    -rw-r--r-- 1 dev dev 182K Dec 30 21:26 fr02-data.json
    -rw-r--r-- 1 dev dev  694 Dec 30 21:26 fr02-layout.json
    -rw-r--r-- 1 dev dev 363K Dec 30 21:26 fr02-long-data.json
    -rw-r--r-- 1 dev dev  694 Dec 30 21:26 fr02-long-layout.json
    -rw-r--r-- 1 dev dev 1.2K Dec 30 21:26 fr02-long.json
    -rw-r--r-- 1 dev dev 846K Dec 30 21:26 s01-data.json
    -rw-r--r-- 1 dev dev 1.7K Dec 30 21:26 s01-layout.json
    -rw-r--r-- 1 dev dev 137K Dec 30 21:26 s02-data.json
    -rw-r--r-- 1 dev dev 1.4K Dec 30 21:26 s02-layout.json
    {
      "description": "Super Smoother: three critical periods on ANT one-minute prices",
      "series": {
        "ant": {
          "type": "trade",
          "mnemonic": "ANT@NASDAQ-GS, US03703U1079, 1min",
          "description": "Anthropic, PBC Class A Common Stock, 1 minute closing price, including global session",
          "data": [
            {
              "time": "2026-12-10T08:50:00",
              "price": 120,
              "volume": 36093.270192
         {"description":"SS(10), five-sample mean and exponential average matched to SS(10) at half power","frequencies":[0.0019569471624266144,0.003913894324853229,0.005870841487279843,0.007827788649706457,0.009784735812133072,0.011741682974559686,0.0136986301369863,0{
      "axisLeft": true,
      "axisRight": false,
      "crosshair": true,
      "description": "Super Smoother: a single change of level at sample 128",
      "indicatorPanes": [],
      "linearView": "line",
      "margin": {
        "bottom": 5,
        "left": 0,
        "right": 36,
        "top": 5
      },
      "nav": true,
      "navigationPane": {
        "hasArea": true,
        "hasLine": false,
        "hasTimeAxis": true,
        "height": 30
      },
      "pricePane": {
        "annotations": [
          {
            "color": "#adc1d4",
            "dash": "3,4",
            "time": "2025-07-01",
            "type": "vline",
            "width": 1.5
          }
        ],
        "height": 410,
        "lines": [
          {
            "color": "#ffb74d",
            "dash": "5,2",
            "interpolation": "linear",
            "series": "ss-5",
            "width": 1.8
          },
          {
            "color": "#81c784",
            "interpolation": "linear",
            "series": "ss-10",
            "width": 2.2
          },
          {
            "color": "#ce93d8",
            "dash": "10,3",
            "interpolation": "linear",
            "series": "ss-20",
            "width": 2
          }
        ],
        "series": [
          "step"
        ],
        "valueFormat": ",.2f",
        "valueMarginPercentageFactor": 0.05
      },
      "selection": {
        "from": "2025-06-13",
        "to": "2025-09-03"
      },
      "timeAnnotationFormat": "%Y-%m-%d",
      "timeTicksFormat": "%b %d",
      "volumeInPricePane": false,
      "width": "100%",
      "widthMin": 600
    }
    description [
      '0', '1', '2', '3',
      '4', '5', '6', '7',
      '8', '9'
    ]
    series [ 'ant', 'ss-5', 'ss-10', 'ss-20' ]
    description [
      '0', '1', '2', '3',
      '4', '5', '6', '7',
      '8', '9'
    ]
    series [ 'step', 'ss-5', 'ss-10', 'ss-20' ]
    description [
      '0', '1', '2', '3',
      '4', '5', '6', '7',
      '8', '9'
    ]
    frequencies [ 511, 0.0019569471624266144 ]
    series [ 'ss-10', 'sma-5', 'ema' ]
    signalLength []
    /usr/bin/convert
    Traceback (most recent call last):
      File "<string>", line 1, in <module>
        import cairosvg
    ModuleNotFoundError: No module named 'cairosvg'
    ✗ (1) • 76ms

## Activity

    Opened https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cycle-analytics-for-traders-978-1-118-72851-2

## Activity

    Searched the web for "Cycle Analytics for Traders" Ehlers site:wiley-vch.de

## Activity

    Searched the web for "9781118728604" 2013 Ehlers publication Wiley online library DOI cycle analytics traders ebook 2013

## Assistant

All four charts exported. I’ll check the plotted values against the equations and look for a clear reversal in the market data.

## Activity

    $ cd /tmp/ss-study.3mki0Q; node - <<'JS'
        for(const key of ['s01','s02','fr02']){const chart = require('./'+key+'-data.json');for (const [name,value] of Object.entries(chart.series))console.log(name,value.mnemonic,value.data?.length,value.data?.slice(0,2),value.warmup,value.amplitudeDecibel?.data.slice(0,2),value.phaseDegrees?.data.slice(0,2));}
        JS
    ant ANT@NASDAQ-GS, US03703U1079, 1min 2048 [
      { time: '2026-12-10T08:50:00', price: 120, volume: 36093.270192 },
      { time: '2026-12-10T08:51:00', price: 120.1, volume: 16958.081829 }
    ] undefined undefined undefined
    ss-5 ss(5) 2048 [
      { time: '2026-12-10T08:50:00', value: 120.34750474127347 },
      { time: '2026-12-10T08:51:00', value: 120.09994632182804 }
    ] undefined undefined undefined
    ss-10 ss(10) 2048 [
      { time: '2026-12-10T08:50:00', value: 120.6356582544675 },
      { time: '2026-12-10T08:51:00', value: 120.40112984424228 }
    ] undefined undefined undefined
    ss-20 ss(20) 2048 [
      { time: '2026-12-10T08:50:00', value: 120.92603494533729 },
      { time: '2026-12-10T08:51:00', value: 120.7899031405431 }
    ] undefined undefined undefined
    step 100 to 110 384 [
      { time: '2025-01-02T00:00:00', value: 100 },
      { time: '2025-01-03T00:00:00', value: 100 }
    ] undefined undefined undefined
    ss-5 ss(5) 384 [
      { time: '2025-01-02T00:00:00', value: null },
      { time: '2025-01-03T00:00:00', value: null }
    ] undefined undefined undefined
    ss-10 ss(10) 384 [
      { time: '2025-01-02T00:00:00', value: null },
      { time: '2025-01-03T00:00:00', value: null }
    ] undefined undefined undefined
    ss-20 ss(20) 384 [
      { time: '2025-01-02T00:00:00', value: null },
      { time: '2025-01-03T00:00:00', value: null }
    ] undefined undefined undefined
    ss-10 ss(10) undefined undefined 3 [ 0, -0.000041496076549127094 ] [ -0.6417397357403626, -1.2836304565893744 ]
    sma-5 sma(5) undefined undefined 5 [ 0, -0.0009810996018080752 ] [ -0.703124999999991, -1.4062499999999967 ]
    ema ema(3, 0.45065543) undefined undefined 3 [ 0, -0.0013264889388154121 ] [ -0.42853073491267724, -0.8569384189731168 ]
    ✓ • 0ms

## Activity

    $ cd /tmp/ss-study.3mki0Q && python3 -B - <<'PY'
        import json,math,cmath
        from math import pi,sqrt,exp,cos,log10
        market,step=[json.load(open(stem+'-data.json'))['series'] for stem in ('s01','s02')]
        for name,series in step.items():
            values=[row['value'] for row in series['data']]
            if name=='step': assert values==[100]*128+[110]*256;continue
            assert values[:2]==[None,None]
            tail=values[128:]; peak=max(tail); offset=tail.index(peak);dip=min(tail[offset:]);print(name, 'flat max err',max(abs(val-100) for val in values[2:128]), 'first',tail[0], 'thresholds', [next(index for index,value in enumerate(tail) if value>=threshold) for threshold in [101,109,110]],'peak',peak,offset, 'dip',dip,tail.index(dip),'settling',1+max(index for index,value in enumerate(tail) if abs(value-110)>.2),'final',tail[-1]);print(tail[:8])
        records=[(price['time'][11:16],price['price'],short['value'],middle['value'],long['value']) for price,short,middle,long in zip(*(series['data'] for series in market.values())) if '2026-12-11T09:15'<=price['time']<'2026-12-11T16:16']
        print('count',len(records));
        for index,row in enumerate(records):
            if index%30==0 or index in range(14,36) or (index and row[1]-records[index-1][1]<-.3 and row[3]>records[index-1][3]):print(row[0],*(round(val,4) for val in row[1:]))
        for length in (2,3,10):
            for _,start,end in sorted([(min(start[1]-end[1],end[3]-start[3]),start,end) for start,end in zip(records,records[length:])],reverse=True)[:2]:print('turn',start,end)
        for stem in ('fr01','fr02'):
            data,expanded=[json.load(open(stem+suffix+'-data.json'))['series'] for suffix in ('','-long')]
            for name,series in data.items():
                if name.startswith('ss'):
                    angle=sqrt(2)*pi/int(name[3:]); radius=exp(-angle); second=2*radius*cos(angle); third=-radius**2;first=1-second-third
                    transfer=lambda delay:first/2*(1+delay)/(1-second*delay-third*delay**2)
                    for study in [market,step]:
                        inputs=[row.get('value',row.get('price')) for row in next(iter(study.values()))['data']]; outputs=[row['value'] for row in study[name]['data']];print('recursion error',name,max(abs(first*(inputs[index]+inputs[index-1])/2+second*outputs[index-1]+third*outputs[index-2]-outputs[index]) for index in range(4,len(inputs))))
                elif name=='sma-5': transfer=lambda delay:sum(delay**index for index in range(5))/5
                else: transfer=lambda delay:.45065543409703324/(1-(1-.45065543409703324)*delay)
                freq=lambda index:transfer(cmath.exp(-2j*pi*index/1024))
                expected=[freq(index) for index in range(1,512)];amp=series['amplitudeDecibel']['data'];phase=series['phaseDegrees']['data'];long=expanded[name];diff=[amp[index]-long['amplitudeDecibel']['data'][2*index+1] for index in range(511)]; print(name, 'gain range',min(amp),max(amp),'phase range',min(phase),max(phase),'max db error',max(abs(actual-20*log10(abs(predicted/expected[0]))) for actual,predicted in zip(amp,expected)), 'phase err',max(abs(actual-math.degrees(cmath.phase(predicted))) for actual,predicted in zip(phase,expected)), 'delta db span',max(diff)-min(diff),'delta phase',max(abs(phase[index]-long['phaseDegrees']['data'][2*index+1]) for index in range(511)),'k128 and 256',amp[127],phase[127],amp[255]);
        PY
    ss-5 flat max err 0 first 103.25265005646693 thresholds [0, 2, 2] peak 110.41130645866753 3 dip 109.98178173784798 6 settling 4 final 110
    [103.25265005646693, 108.19208833830726, 110.20354157258458, 110.41130645866753, 110.17887623547587, 110.02320352894309, 109.98178173784798, 109.98662805578387]
    ss-10 flat max err 0 first 101.26597400805906 thresholds [0, 4, 5] peak 110.43074155415665 6 dip 109.98148860899914 13 settling 9 final 110.00000000000003
    [101.26597400805906, 103.99800402544346, 106.64120014620806, 108.57862063559675, 109.73525266282778, 110.27793947853002, 110.43074155415665, 110.38451846456863]
    ss-20 flat max err 0 first 100.39518159550849 thresholds [1, 8, 10] peak 110.43146569601105 13 dip 109.98142404752436 27 settling 19 final 109.99999999999989
    [100.39518159550849, 101.40773334570363, 102.73616418462147, 104.16216784516554, 105.53803697484918, 106.77301217508884, 107.82002694940819, 108.66375417081655]
    count 421
    09:15 118.16 118.1622 118.0364 117.8724
    09:29 117.6 117.6648 117.8564 118.1401
    09:30 119.42 118.1985 117.9594 118.1106
    09:31 119.326 119.0528 118.3596 118.1914
    09:32 117.89 118.9079 118.5871 118.2762
    09:33 118.14 118.3025 118.5358 118.3099
    09:34 117.13 117.7659 118.2866 118.2782
    09:35 116.52 117.0631 117.8141 118.143
    09:36 115.4599 116.2461 117.1579 117.8861
    09:37 115.08 115.4729 116.41 117.5146
    09:38 114.89 115.0248 115.7417 117.0765
    09:39 115.075 114.9215 115.2746 116.63
    09:40 114.905 114.9486 115.0105 116.214
    09:41 115.3614 115.0733 114.9329 115.8619
    09:42 115.1546 115.2145 114.9833 115.5883
    09:43 115.345 115.2614 115.0715 115.3861
    09:44 115.47 115.3644 115.1929 115.2582
    09:45 115.735 115.5367 115.3465 115.2033
    09:46 116.4 115.9111 115.5922 115.2364
    09:47 116.53 116.3348 115.9143 115.3548
    09:48 116.12 116.4001 116.1507 115.5074
    09:49 117.255 116.5981 116.3838 115.6985
    09:50 117.5866 117.1668 116.7423 115.9572
    09:54 117.57 117.9227 117.9468 117.2151
    10:06 117.58 117.8768 117.9233 117.6905
    10:11 118.065 118.3626 118.2488 118.0167
    10:15 118.66 118.7908 118.7043 118.4298
    10:33 120.06 120.4967 120.4249 120.0748
    10:45 119.775 119.6535 119.5989 119.5087
    11:15 118.825 118.7431 118.9514 119.2888
    11:18 118.8009 119.0016 118.8863 119.045
    11:29 119.2 119.3812 119.3038 119.3014
    11:45 117.48 117.7678 117.965 118.5101
    12:15 118.465 118.5178 118.6734 118.685
    12:45 117.88 117.969 117.9414 117.873
    13:15 117.88 118.0314 118.0609 117.885
    13:45 119.27 119.2841 119.1928 119.0133
    14:10 119.175 119.5726 119.3741 119.2023
    14:15 119.48 119.4938 119.4781 119.3897
    14:45 120.835 120.8436 120.5779 120.3609
    15:15 120.3716 120.4442 120.6456 120.905
    15:45 120.95 120.9086 120.9565 120.7728
    16:15 121.2554 121.2051 121.2298 121.2901
    turn ('09:30', 119.42, 118.19846579013453, 117.95937004288533, 118.1105890184814) ('09:32', 117.89, 118.90791866254469, 118.58712152343028, 118.2761794296429)
    turn ('09:52', 118.195, 117.9717354423635, 117.53013021236742, 116.59954861794394) ('09:54', 117.57, 117.9226689969052, 117.94683198541523, 117.2151293442454)
    turn ('09:30', 119.42, 118.19846579013453, 117.95937004288533, 118.1105890184814) ('09:33', 118.14, 118.30254925151047, 118.53581626871721, 118.30989169022506)
    turn ('10:03', 118.15, 117.72580351025705, 117.45328679181632, 117.52344364189882) ('10:06', 117.58, 117.87684876315865, 117.9233424354235, 117.69053635734136)
    turn ('15:40', 120.7085, 120.74490298634566, 120.54256862352051, 120.2319035755422) ('15:50', 120.28, 121.00969459282942, 121.0684810483448, 121.03330977019806)
    turn ('15:56', 121.475, 121.0963643271472, 120.7032165115136, 120.73252540726533) ('16:06', 121.1159, 121.21667984440839, 121.34109048418276, 121.45937504557101)
    recursion error ss-5 2.842170943040401e-14
    recursion error ss-5 2.842170943040401e-14
    ss-5 gain range -58.54352640852858 0 phase range -90.06717152194966 -0.2732506096649933 max db error 2.6290081223123707e-13 phase err 4.334310688136611e-12 delta db span 4.312106227644108e-13 delta phase 2.7711166694643907e-12 k128 and 256 -0.8579365914873429 -39.826974254919165 -6.5644740702824915
    recursion error ss-10 0.0
    recursion error ss-10 0.0
    ss-10 gain range -70.39007574948306 0 phase range -108.05388505974656 -0.6417397357403626 max db error 1.9042545318370685e-12 phase err 3.107913926214678e-11 delta db span 2.7711166694643907e-12 delta phase 2.1657342585967854e-11 k128 and 256 -5.606375616206679 -88.54070121533374 -17.21416320689474
    recursion error ss-20 0.0
    recursion error ss-20 0.0
    ss-20 gain range -82.41894678223117 0 phase range -127.28714329091892 -1.420044842090236 max db error 1.9326762412674725e-12 phase err 8.630252068542177e-11 delta db span 4.831690603168681e-12 delta phase 1.2934719961776864e-10 k128 and 256 -16.266259400096757 -125.2286318635732 -29.151877099267995
    recursion error ss-10 0.0
    recursion error ss-10 0.0
    ss-10 gain range -70.39007574948306 0 phase range -108.05388505974656 -0.6417397357403626 max db error 1.9042545318370685e-12 phase err 3.107913926214678e-11 delta db span 2.7711166694643907e-12 delta phase 2.1657342585967854e-11 k128 and 256 -5.606375616206679 -88.54070121533374 -17.21416320689474
    sma-5 gain range -59.63379290320538 0 phase range -143.43750000000247 71.71874999999767 max db error 2.1387336346379016e-12 phase err 7.979394922585925e-12 delta db span 1.1084466677857563e-12 delta phase 6.814104835939361e-12 k128 and 256 -6.323559357433841 -90.00000000000001 -13.979073064191104
    ema gain range -10.72558834254326 0 phase range -33.322025566977196 -0.12465188550542426 max db error 1.0658141036401503e-14 phase err 4.085620730620576e-14 delta db span 1.5987211554602254e-14 delta phase 6.394884621840902e-14 k128 and 256 -4.123339520538595 -32.422758411902365 -8.0680396179432
    ✓ • 21ms

## Activity

    Opened https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html

## Activity

    Searched the web for site:traders.com January 2014 ehlers Predictive Successful traders tips AmiBroker

## Activity

    Searched for 'Predictive' in https://store.traders.com/january2014.html

## Activity

    Opened https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/

## Assistant

At 09:30–09:32, price fell while SS(10) rose. I’ll use that example and draw the two diagrams explaining why filter memory matters.

## Activity

    $ apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: notes/indicators/john-ehlers/super-smoother/assets/filter-structure.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="1040" height="420" viewBox="0 0 1040 420" role="img" aria-labelledby="title desc">
        +  <title id="title">Super Smoother: three contributions to each output</title>
        +  <desc id="desc">The mean of the current and previous inputs is multiplied by c1. A sum adds the previous internal output times c2 and the output two samples ago times c3. The sum always feeds memory, but only becomes visible from the third accepted observation.</desc>
        +  <defs>
        +    <marker id="tip" markerWidth="8" markerHeight="8" refX="7" refY="4" orient="auto">
        +      <path d="M0 0 L8 4 L0 8 Z" fill="#b6c9dc"/>
        +    </marker>
        +  </defs>
        +  <rect width="1040" height="420" fill="#101923"/>
        +  <g font-family="sans-serif" fill="#eff6ff" font-size="20" text-anchor="middle">
        +    <g fill="#1a3041" stroke="#77c9ef" stroke-width="1.6">
        +      <rect x="175" y="48" width="162" height="90" rx="10"/>
        +      <rect x="396" y="62" width="99" height="62" rx="10"/>
        +    </g>
        +    <g fill="#29263c" stroke="#ce93d8" stroke-width="1.6">
        +      <rect x="175" y="200" width="162" height="58" rx="10"/>
        +      <rect x="175" y="304" width="162" height="58" rx="10"/>
        +      <rect x="396" y="200" width="99" height="58" rx="10"/>
        +      <rect x="396" y="304" width="99" height="58" rx="10"/>
        +    </g>
        +    <g fill="none" stroke="#b6c9dc" stroke-width="2.4" marker-end="url(#tip)">
        +      <path d="M111 72 H172"/><path d="M111 114 H172"/>
        +      <path d="M337 93 H393"/><path d="M495 93 H576"/>
        +      <path d="M337 229 H393"/><path d="M337 333 H393"/>
        +      <path d="M495 229 H594 V120"/><path d="M495 333 H629 V120"/>
        +      <path d="M646 93 H780"/>
        +      <path d="M711 93 V392 H135 V229 H172"/>
        +      <path d="M256 258 V301"/>
        +    </g>
        +    <circle cx="611" cy="93" r="34" fill="#1e3c36" stroke="#81c784" stroke-width="2"/>
        +    <circle cx="711" cy="93" r="5" fill="#81c784"/>
        +    <rect x="783" y="48" width="229" height="90" rx="10" fill="#1e3c36" stroke="#81c784" stroke-width="1.6"/>
        +    <text x="62" y="79">xₜ</text><text x="62" y="121">xₜ₋₁</text>
        +    <text x="256" y="84">Input mean</text><text x="256" y="115" fill="#9edfff">(xₜ + xₜ₋₁) / 2</text>
        +    <text x="445" y="101">× c₁</text><text x="611" y="104" font-size="31">Σ</text>
        +    <text x="711" y="69" fill="#a6e8b1">yₜ</text>
        +    <text x="898" y="84">Report yₜ</text><text x="898" y="113" font-size="18" fill="#bdf0c5">from sample 3</text>
        +    <text x="256" y="236">Delay 1</text><text x="256" y="340">Delay 1</text>
        +    <text x="364" y="211" fill="#e6c4ef">yₜ₋₁</text><text x="364" y="315" fill="#e6c4ef">yₜ₋₂</text>
        +    <text x="445" y="236">× c₂</text><text x="445" y="340">× c₃</text>
        +    <g text-anchor="start" font-size="18">
        +      <text x="743" y="231" fill="#a6e8b1" font-weight="bold">Internal history</text>
        +      <text x="743" y="262">Store every result,</text>
        +      <text x="743" y="288">including the first two.</text>
        +      <text x="743" y="332" fill="#e6c4ef">Each delay holds back</text>
        +      <text x="743" y="358" fill="#e6c4ef">one accepted sample.</text>
        +    </g>
        +  </g>
        +</svg>
        *** Add File: notes/indicators/john-ehlers/super-smoother/assets/nyquist-cancellation.svg
        +<svg xmlns="http://www.w3.org/2000/svg" width="1040" height="400" viewBox="0 0 1040 400" role="img" aria-labelledby="title desc">
        +  <title id="title">What survives an average of adjacent observations?</title>
        +  <desc id="desc">The input mean keeps a constant of four, follows a ramp of two through seven half a sample behind, and removes a sequence alternating between one and minus one. The five means align with the later sample in each pair.</desc>
        +  <rect width="1040" height="400" fill="#101923"/>
        +  <g font-family="sans-serif" fill="#ebf3fb" text-anchor="middle" font-size="20">
        +    <rect x="180" y="57" width="363" height="311" rx="12" fill="#192e3d"/>
        +    <rect x="639" y="57" width="363" height="311" rx="12" fill="#19322f"/>
        +    <text x="361" y="36" fill="#9edfff" font-weight="bold">Six inputs</text>
        +    <text x="820" y="36" fill="#a6e8b1" font-weight="bold">Five adjacent means</text>
        +    <g fill="#c4d3e2" font-size="16">
        +      <text x="212" y="85">0</text><text x="272" y="85">1</text><text x="332" y="85">2</text>
        +      <text x="392" y="85">3</text><text x="452" y="85">4</text><text x="512" y="85">5</text>
        +      <text x="731" y="85">1</text><text x="791" y="85">2</text><text x="851" y="85">3</text>
        +      <text x="911" y="85">4</text><text x="971" y="85">5</text>
        +    </g>
        +    <g text-anchor="start">
        +      <text x="27" y="85" font-size="16" fill="#c4d3e2">Sample index</text>
        +      <text x="27" y="143">Constant</text><text x="27" y="229">Ramp</text><text x="27" y="315">Alternating</text>
        +    </g>
        +    <path d="M195 178 H528 M195 264 H528 M654 178 H987 M654 264 H987" stroke="#435867"/>
        +    <g stroke="#ffb74d" stroke-width="2" fill="none">
        +      <rect x="244" y="193" width="116" height="58" rx="8"/>
        +      <rect x="244" y="279" width="116" height="58" rx="8"/>
        +      <rect x="763" y="193" width="56" height="58" rx="8"/>
        +      <rect x="763" y="279" width="56" height="58" rx="8"/>
        +    </g>
        +    <g font-size="23">
        +      <text y="144" x="212 272 332 392 452 512">444444</text>
        +      <text y="230" x="212 272 332 392 452 512">234567</text>
        +      <text x="212" y="316">+1</text><text x="272" y="316">−1</text><text x="332" y="316">+1</text>
        +      <text x="392" y="316">−1</text><text x="452" y="316">+1</text><text x="512" y="316">−1</text>
        +      <text y="144" x="731 791 851 911 971">44444</text>
        +      <text x="731" y="230">2.5</text><text x="791" y="230">3.5</text><text x="851" y="230">4.5</text>
        +      <text x="911" y="230">5.5</text><text x="971" y="230">6.5</text>
        +      <text y="316" x="731 791 851 911 971">00000</text>
        +    </g>
        +    <path d="M563 136 H617 M607 126 L617 136 L607 146 M563 222 H617 M607 212 L617 222 L607 232 M563 308 H617 M607 298 L617 308 L607 318" stroke="#b6c9dc" stroke-width="3" fill="none"/>
        +  </g>
        +</svg>
        *** End Patch
        PATCH
        ls -lh notes/indicators/john-ehlers/super-smoother/assets; git status --short
    Success. Updated the following files:
    A notes/indicators/john-ehlers/super-smoother/assets/filter-structure.svg
    A notes/indicators/john-ehlers/super-smoother/assets/nyquist-cancellation.svg
    total 3.3M
    -rw-r--r-- 1 dev dev 3.1K Dec 30 21:29 filter-structure.svg
    -rw-r--r-- 1 dev dev 574K Dec 30 21:26 fr01.html
    -rw-r--r-- 1 dev dev 1.1K Dec 30 21:26 fr01.json
    -rw-r--r-- 1 dev dev  57K Dec 30 21:26 fr01.svg
    -rw-r--r-- 1 dev dev 573K Dec 30 21:26 fr02.html
    -rw-r--r-- 1 dev dev 1.2K Dec 30 21:26 fr02.json
    -rw-r--r-- 1 dev dev  57K Dec 30 21:26 fr02.svg
    -rw-r--r-- 1 dev dev 2.7K Dec 30 21:29 nyquist-cancellation.svg
    -rw-r--r-- 1 dev dev  743 Dec 30 21:25 run.sh
    -rw-r--r-- 1 dev dev 983K Dec 30 21:26 s01.html
    -rw-r--r-- 1 dev dev  793 Dec 30 21:26 s01.json
    -rw-r--r-- 1 dev dev 368K Dec 30 21:26 s01.svg
    -rw-r--r-- 1 dev dev 570K Dec 30 21:26 s02.html
    -rw-r--r-- 1 dev dev 1.1K Dec 30 21:26 s02.json
    -rw-r--r-- 1 dev dev  79K Dec 30 21:26 s02.svg
    -rw-r--r-- 1 dev dev 5.8K Dec 30 21:25 step-up.csv
    -rw-r--r-- 1 dev dev  234 Dec 30 21:25 step-up.json
    ?? codex-session-01a2c85f-6fe7-7143-b40a-2eebcd822eb6.md
    ?? notes/indicators/john-ehlers/super-smoother/
    ✓ • 0ms

## Activity

    Searched the web for "Super Smoothers" "Cybernetic Analysis" John Wiley 2004 Ehlers chapter 13 Wiley ISBN

## Activity

    Searched the web for site:wiley.com Cycle Analytics for Traders 2013 Wiley 'Ehlers' 9781118728604 December 2013

## Activity

    Opened https://www.wiley.com/en-in/Cybernetic%2BAnalysis%2Bfor%2BStocks%2Band%2BFutures%3A%2BCutting-Edge%2BDSP%2BTechnology%2Bto%2BImprove%2BYour%2BTrading-p-9780471463078

## Activity

    Opened https://technical.traders.com/traderstips/articles/predictive-and-successful-indicators-0000006381/

## Assistant

The five ports’ focused tests passed. I’ll inspect the rendered charts and diagrams for clipping, labels and line visibility.

## Activity

    $ cd notes/indicators/john-ehlers/super-smoother/assets && NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules node <<'JS'
        const {chromium}=require('playwright'); const {resolve}=require('node:path'); const {pathToFileURL}=require('node:url');
        (async()=>{ const browser=await chromium.launch(); const page=await browser.newPage({offline:true}); for (const file of require('node:fs').readdirSync('.').filter(name=>name.endsWith('.svg'))){await page.goto(pathToFileURL(resolve(file)).href);const frame=page.locator('svg').first(); await frame.screenshot({path:`/tmp/ss-study.3mki0Q/${file}.png`});console.log(file,await frame.boundingBox());await page.setContent(`<style>body{margin:0}</style><img width="760" src="${pathToFileURL(resolve(file)).href}">`); await page.locator('img').screenshot({path:`/tmp/ss-study.3mki0Q/${file}-small.png`});}await browser.close()})()
        JS
    filter-structure.svg { x: 0, y: 0, width: 1040, height: 420 }
    node:internal/process/promises:324
        triggerUncaughtException(err, true /* fromPromise */);
        ^
    
    page.setContent: InvalidStateError: Failed to execute 'open' on 'Document': Only HTML documents support open().
        at eval (eval at evaluate (:303:30), <anonymous>:2:22)
        at UtilityScript.evaluate (<anonymous>:305:16)
        at UtilityScript.<anonymous> (<anonymous>:1:44)
    Call log:
      - setting frame content, waiting until "load"
    
        at [stdin]:2:407 {
      log: [ '  - setting frame content, waiting until "load"' ]
    }
    
    Node.js v26.13.0
    ✗ (1) • 435ms

## Activity

    $ cd notes/indicators/john-ehlers/super-smoother/assets && NODE_PATH=/home/dev/.npm/_npx/e41f203b7505f1fb/node_modules node <<'JS'
        const {chromium}=require('playwright'); const {resolve}=require('node:path'); const {pathToFileURL}=require('node:url');
        (async()=>{ const browser=await chromium.launch(); const page=await browser.newPage({offline:true,viewport:{width:1600,height:1100}}); for (const file of require('node:fs').readdirSync('.').filter(name=>name.endsWith('.svg'))){await page.goto(pathToFileURL(resolve(file)).href);const frame=page.locator('svg').first(); await frame.screenshot({path:`/tmp/ss-study.3mki0Q/${file}.png`});console.log(file,await frame.boundingBox());await page.goto('about:blank');await page.setContent(`<style>body{margin:0}</style><img width="760" src="data:image/svg+xml;base64,${require('node:fs').readFileSync(file).toString('base64')}">`); await page.locator('img').screenshot({path:`/tmp/ss-study.3mki0Q/${file}-small.png`});}await browser.close()})()
        JS
    filter-structure.svg { x: 0, y: 0, width: 1040, height: 420 }
    fr01.svg { x: 0, y: 0, width: 1416, height: 492 }
    fr02.svg { x: 0, y: 0, width: 1416, height: 492 }
    nyquist-cancellation.svg { x: 0, y: 0, width: 1040, height: 400 }
    s01.svg { x: 0, y: 0, width: 1416, height: 529 }
    s02.svg { x: 0, y: 0, width: 1416, height: 509 }
    ✓ • 1.80s

## Activity

    $ cd /tmp/ss-study.3mki0Q; montage *small.png -tile 2x3 -geometry +2+2 small.png; montage s0?.svg.png fr0?.svg.png -tile 1x4 -geometry +2+2 large.png; montage filter-structure.svg.png nyquist-cancellation.svg.png -tile 1x2 -geometry +2+2 diagrams.png
    ✓ • 301ms

## Activity

    Viewed image /tmp/ss-study.3mki0Q/small.png

## Activity

    Viewed image /tmp/ss-study.3mki0Q/large.png

## Activity

    Viewed image /tmp/ss-study.3mki0Q/diagrams.png

## Activity

    Searched the web for "Predictive And Successful Indicators" "2014" Ehlers traders.com

## Activity

    Searched the web for site:wiley.com Ehlers Cycle Analytics for Traders "2013" ISBN 9781118728604

## Activity

    Opened https://www.wiley.com/en-us/cycle-analytics-for-traders-advanced-technical-trading-concepts-downloadable-software-p-9781118728604

## Reasoning

I'm checking if my time budget is sufficient. It seems I have plenty, which is reassuring. Now I need to create an article from scratch and consider using Hamming for indirect citations.

## Activity

    $ rg -n 'Hamming|page 49|\[1\]' ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch3.md | cut -c1-235 | head; python3 -B -c 'print(91.5+.2531948016118099*(94.815-91.5)/2)'; rg -n -i 'tolerance|epsilon|closeTo|1e-|places' ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts go/indicators/johnehlers/supersmoother/supersmoother_test.go | head -15; ls -l rs/target/debug/istudy zig/zig-out/bin/istudy; ls -lah notes/indicators/shared/data/ant*; ls /tmp/ss-study.3mki0Q | head
    51:Instead of transfer response’s having a least-squares best fit, as with the SMA, we can also arrange to obtain a least-squares best fit to a quadratic equation. This means we can accommodate some bowing in the data while getting o
    80:\text{Output} &= c_1 \cdot \text{Input} - c_2 \cdot \text{Output}[1] - c_3 \cdot \text{Output}[2]
    95:\text{Output} &= d_1 \cdot \text{Input} - d_2 \cdot \text{Output}[1] - d_3 \cdot \text{Output}[2] - d_4 \cdot \text{Output}[3]
    116:\text{Output} &= c_1 \cdot (\text{Input} + \text{Input}[1]) / 2 + c_2 \cdot \text{Output}[1] + c_3 \cdot \text{Output}[2]
    155:1. R. W. Hamming, Digital Filters, 3rd ed. (Upper Saddle River, NJ: ­Prentice Hall, 1997), 49.
    91.91967038367157
    go/indicators/johnehlers/supersmoother/supersmoother_test.go:83:                bound := math.Max(1e-11, math.Abs(target)*1e-11)
    go/indicators/johnehlers/supersmoother/supersmoother_test.go:87:                if math.Abs(filter.Value()-actual) > 1e-15 {
    go/indicators/johnehlers/supersmoother/supersmoother_test.go:125:                } else if math.Abs(left-right) > 1e-15 {
    go/indicators/johnehlers/supersmoother/supersmoother_test.go:145:                } else if math.Abs(left-right) > 1e-15 {
    go/indicators/johnehlers/supersmoother/supersmoother_test.go:172:    if math.Abs(lastConstant-7.0) > 1e-12 {
    go/indicators/johnehlers/supersmoother/supersmoother_test.go:188:    if math.Abs(lastNyquist) > 1e-12 {
    go/indicators/johnehlers/supersmoother/supersmoother_test.go:321:        } else if math.Abs(barScalar.Value-directScalar.Value) > 1e-15 {
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:57:                    const bound = Math.max(1e-11, Math.abs(target) * 1e-11);
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:59:                    expect(Math.abs(indicator.value() - actual)).toBeLessThanOrEqual(1e-15);
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:77:                    expect(Math.abs(left - right)).toBeLessThanOrEqual(1e-15);
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:91:                    expect(Math.abs(left - right)).toBeLessThanOrEqual(1e-15);
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:105:        expect(Math.abs(constantOutputs[constantOutputs.length - 1] - 7.0)).toBeLessThanOrEqual(1e-12);
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:112:        expect(Math.abs(lastNyquist)).toBeLessThanOrEqual(1e-12);
    ts/indicators/john-ehlers/super-smoother/super-smoother.spec.ts:193:                expect(Math.abs(barScalar.value - refScalar.value)).toBeLessThanOrEqual(1e-15);
    -rwxr-xr-x 2 dev dev 26520240 Dec 29 21:13 rs/target/debug/istudy
    -rwxr-xr-x 1 dev dev 66015480 Dec 29 22:01 zig/zig-out/bin/istudy
    -rw-r--r-- 1 dev dev 1.6K Dec 25 21:14 notes/indicators/shared/data/ant-settings.json
    -rw-r--r-- 1 dev dev 532K Dec 12 13:29 notes/indicators/shared/data/ant.csv
    diagrams.png
    filter-structure.svg-small.png
    filter-structure.svg.png
    fr01-data.json
    fr01-layout.json
    fr01-long-data.json
    fr01-long-layout.json
    fr01-long.json
    fr01.svg-small.png
    fr01.svg.png
    ✓ • 0ms

## Activity

    $ curl -LsS --max-time 15 'https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html' | rg -i 'function SuperSmoother|^.*<title>|<h[1-3].*amibroker' | head -7
    curl: (7) Failed to connect to localhost port 3128 after 0 ms: Couldn't connect to server
    ✓ • 0ms

## Activity

    $ curl -LsS --max-time 15 'https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html' | rg -i 'function SuperSmoother|^.*<title>|<h[1-3].*amibroker' | head -7; curl -LsS --max-time 15 'https://api.crossref.org/works?query.bibliographic=cycle%20analytics%20for%20traders%20Ehlers&rows=3&select=title,author,DOI,issued,ISBN' | head -c 1600; curl -LsS --max-time 15 'https://api.crossref.org/works?query.bibliographic=Cybernetic%20Analysis%20for%20Stocks%20and%20Futures%20Ehlers&rows=3&select=title,author,DOI,issued,ISBN' | head -c 1500
    <title>Attention Required! | Cloudflare</title>
    {"status":"ok","message-type":"work-list","message-version":"1.0.0","message":{"facets":{},"total-results":560577,"items":[{"title":["Cycle Analytics for Traders"],"author":[{"given":"John F.","family":"Ehlers","sequence":"first","affiliation":[],"role":[{"vocabulary":"crossref","role":"author"}]}],"DOI":"10.1002\/9781118728611","issued":{"date-parts":[[2013,11,18]]},"ISBN":["9781118728512","9781118728611"]},{"title":["Front Matter"],"DOI":"10.1002\/9781118728611.fmatter","issued":{"date-parts":[[2013,11,18]]},"ISBN":["9781118728512","9781118728611"]},{"title":["Index"],"DOI":"10.1002\/9781118728611.index","issued":{"date-parts":[[2013,11,18]]},"ISBN":["9781118728512","9781118728611"]}],"items-per-page":3,"query":{"start-index":0,"search-terms":null}}}{"status":"ok","message-type":"work-list","message-version":"1.0.0","message":{"facets":{},"total-results":6814769,"items":[{"title":["Futures, spots, stocks and bonds: Multi\u2010asset portfolio analysis"],"author":[{"given":"Haim","family":"Levy","sequence":"first","affiliation":[],"role":[{"role":"author","vocabulary":"crossref"}]}],"DOI":"10.1002\/fut.3990070404","issued":{"date-parts":[[1987,8]]}},{"title":["Affect Theory for Uncertain Futures"],"author":[{"given":"Carolyn","family":"Pedwell","sequence":"first","affiliation":[],"role":[{"vocabulary":"crossref","role":"author"}]}],"DOI":"10.25620\/e250521_3","issued":{"date-parts":[[2025,5,21]]}},{"title":["The Cybernetic Prediction"],"author":[{"given":"Egl\u0117","family":"Rindzevi\u010di\u016bt\u0117","sequence":"first","affiliation":[{"name":"Criminology and Sociology, Kingston University"}],"role":[{"vocabulary":"crossref","role":"author"}]}],"DOI":"10.1093\/oxfordhb\/9780198806820.013.25","issued":{"date-parts":[[2021,2,10]]},"ISBN":["0198806825","9780198806820","9780191898358"]}],"items-per-page":3,"query":{"start-index":0,"search-terms":null}}}
    ✓ • 3.68s

## Activity

    $ for url in 'https://doi.org/10.1002/9781118728611' 'https://api.crossref.org/works/10.1002/9781118728611.ch3' 'https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8' 'https://traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html' 'https://technical.traders.com/archive/article.asp?file=%5CV32%5CC01%5C692EHLE.pdf' 'https://store.traders.com/january2014.html'; do echo "$url"; curl -LsS --max-time 15 -w '\nurl=%{url_effective} http=%{http_code}\n' "$url" | rg -i -a '(<title|^url=|super smoothers|predictive and successful|function SuperSmoother|^\{"status"|Ehlers, John F|AmiBroker: January)' | cut -c1-280 | head -9; done
    https://doi.org/10.1002/9781118728611
    <!DOCTYPE html><html lang="en-US"><head><title>Just a moment...</title><meta http-equiv="Content-Type" content="text/html; charset=UTF-8"><meta http-equiv="X-UA-Compatible" content="IE=Edge"><meta name="robots" content="noindex,nofollow"><meta name="viewport" content="width=devic
    url=https://onlinelibrary.wiley.com/doi/book/10.1002/9781118728611 http=403
    https://api.crossref.org/works/10.1002/9781118728611.ch3
    {"status":"ok","message-type":"work","message-version":"1.0.0","message":{"indexed":{"date-parts":[[2026,11,12]],"date-time":"2026-11-12T06:47:09Z","timestamp":1794466029628,"version":"4.9.1"},"edition-number":"1","reference-count":0,"publisher":"Wiley","isbn-type":[{"value":"978
    url=https://api.crossref.org/works/10.1002/9781118728611.ch3 http=200
    https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8
        <title>Wiley-VCH - Cybernetic Analysis for Stocks and Futures</title>
        <p class="author">Ehlers, John F.</p><p class="series">Wiley Trading Series</p>    <div class="row productrow">
    CHAPTER 13: Super Smoothers.<br />
    url=https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8 http=200
    https://traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html
    <title>Attention Required! | Cloudflare</title>
    url=https://traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html http=403
    https://technical.traders.com/archive/article.asp?file=%5CV32%5CC01%5C692EHLE.pdf
    <!DOCTYPE html><html lang="en-US"><head><title>Just a moment...</title><meta http-equiv="Content-Type" content="text/html; charset=UTF-8"><meta http-equiv="X-UA-Compatible" content="IE=Edge"><meta name="robots" content="noindex,nofollow"><meta name="viewport" content="width=devic
    url=https://technical.traders.com/archive/article.asp?file=%5CV32%5CC01%5C692EHLE.pdf http=403
    https://store.traders.com/january2014.html
    <!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Strict//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd"><html><head><title>Chapter 1 (January 2014)</title><link rel="stylesheet" type="text/css" href="css-base.css" /><link rel="stylesheet" type="text/css" href="css-element.cs
            <div id="bodyshell"><div id="bodycontent"><div class="breadcrumbs"><a href="index.html">Home</a> &gt; <a href="articles.html">Articles</a> &gt; <a href="volume322014.html">Volume 32 (2014)</a> &gt; Chapter 1 (January 2014)</div><div id="contentarea"><div class="ys_promoca
    url=https://store.traders.com/january2014.html http=200
    ✓ • 2.72s

## Activity

    $ rg -n 'AMIBROKER|AmiBroker:|Tomasz|Janeczko|Amibroker' ../znote/inputs/john-ehlers/tasc/2014-01-predictive-and-successful-indicators/tips/tips.md | head -14; rg -n 'SuperSmoother|Super.Smoother' ../znote/inputs/john-ehlers/tasc/2014-01-predictive-and-successful-indicators/content.md | head -11 | cut -c 1-136; head -3 ../znote/inputs/john-ehlers/2013-cycle-analytics-for-traders/ch3.md; head -8 ts/dist/indicators/john-ehlers/super-smoother/super-smoother.js; ls ts/dist/cmd/istudy; head -45 py/indicators/john_ehlers/super_smoother/params.py; git ls-files --others --exclude-standard notes/indicators/john-ehlers/super-smoother/
    929:## AMIBROKER: January 2014
    944:FIGURE 6: AMIBROKER. Here is a sample price chart of
    947:�Tomasz Janeczko, AmiBroker.comwww.amibroker.com
    952:![FIGURE 6](assets/TT6-Amibroker.gif)
    24:I have developed a stunning new filter that sharply attenuates aliasing noise while minimizing filtering lag. I call this new filter
    26:![Figure 1: EMA vs. SuperSmoother](assets/figure-01.png)
    27:**FIGURE 1: EXPONENTIAL MOVING AVERAGE VS. SUPERSMOOTHER.** An EMA has only modest noise attenuation while a SuperSmoother virtually
    29:The EasyLanguage code to compute the SuperSmoother filter is given in sidebar "EasyLanguage Code To Compute The SuperSmoother Filter.
    47:I call the combination of the SuperSmoother filter and the second-order high-pass filter a roofing filter because it provides a roof
    56:The computation of the MESA Stochastic is a simple one, where the current value of the roofing filter is differenced from the lowest
    69:The SuperSmoother has about two bars of lag, both in the roofing filter and stochastic. You can only make a trade entry on the bar af
    92:Nothing has changed in the indicator calculations. There are still two bars of lag due to the SuperSmoother in the roofing filter and
    101:I have shown a stunning new SuperSmoother filter that eliminates the aliasing noise that plagues much of technical analysis. The sha
    107:I use the principles of the SuperSmoother and roofing filter at StockSpotter.com. The free indicators are all smooth to enable relia
    109:## EasyLanguage Code To Compute The SuperSmoother Filter
    # Chapter 3: Smoothing Filters on Steroids
    
    *“Steroids are for guys who want to cheat their opponents,” said Tom combatively.*
    import { buildMetadata } from '../../core/build-metadata';
    import { IndicatorIdentifier } from '../../core/indicator-identifier';
    import { LineIndicator } from '../../core/line-indicator';
    import { defaultParams, superSmootherMnemonic } from './params';
    export { defaultParams, superSmootherMnemonic };
    function smootherCoefficients(period) {
        const smootherAngle = (Math.SQRT2 * Math.PI) / period;
        const a1 = Math.exp(-smootherAngle);
    csv.d.ts
    csv.d.ts.map
    csv.js
    csv.js.map
    istudy.spec.d.ts
    istudy.spec.d.ts.map
    istudy.spec.js
    istudy.spec.js.map
    layout.d.ts
    layout.d.ts.map
    layout.js
    layout.js.map
    main.d.ts
    main.d.ts.map
    main.js
    main.js.map
    settings.d.ts
    settings.d.ts.map
    settings.js
    settings.js.map
    study.d.ts
    study.d.ts.map
    study.js
    study.js.map
    timezone.d.ts
    timezone.d.ts.map
    timezone.js
    timezone.js.map
    """SuperSmoother parameters."""
    
    from __future__ import annotations
    
    from dataclasses import dataclass
    from typing import Optional
    
    from ....entities.bar_component import BarComponent, DEFAULT_BAR_COMPONENT
    from ....entities.quote_component import QuoteComponent, DEFAULT_QUOTE_COMPONENT
    from ....entities.trade_component import TradeComponent, DEFAULT_TRADE_COMPONENT
    from ...core.component_triple_mnemonic import component_triple_mnemonic
    
    
    @dataclass
    class SuperSmootherParams:
        """Parameters for the SuperSmoother indicator."""
    
        shortest_cycle_period: float = 10.0
        """The shortest cycle period in bars (>= 2.0). Default 10.0."""
    
        bar_component: Optional[BarComponent] = None
        """Bar component used by update_bar(); None defaults to Close and is omitted from the mnemonic."""
    
        quote_component: Optional[QuoteComponent] = None
        """Quote component used by update_quote(); None defaults to Mid and is omitted from the mnemonic."""
    
        trade_component: Optional[TradeComponent] = None
        """Trade component used by update_trade(); None defaults to Price and is omitted from the mnemonic."""
    
    
    Params = SuperSmootherParams
    
    
    def default_params() -> SuperSmootherParams:
        """Return default Ehlers SuperSmoother parameters."""
        return SuperSmootherParams()
    
    
    def format_number(value: float) -> str:
        """Format a float parameter cleanly for mnemonics without '-0'."""
        normalized = 0.0 if value == 0.0 else float(value)
        return f"{normalized:g}"
    
    
    def super_smoother_mnemonic(params: Optional[SuperSmootherParams] = None) -> str:
    notes/indicators/john-ehlers/super-smoother/assets/filter-structure.svg
    notes/indicators/john-ehlers/super-smoother/assets/fr01.html
    notes/indicators/john-ehlers/super-smoother/assets/fr01.json
    notes/indicators/john-ehlers/super-smoother/assets/fr01.svg
    notes/indicators/john-ehlers/super-smoother/assets/fr02.html
    notes/indicators/john-ehlers/super-smoother/assets/fr02.json
    notes/indicators/john-ehlers/super-smoother/assets/fr02.svg
    notes/indicators/john-ehlers/super-smoother/assets/nyquist-cancellation.svg
    notes/indicators/john-ehlers/super-smoother/assets/run.sh
    notes/indicators/john-ehlers/super-smoother/assets/s01.html
    notes/indicators/john-ehlers/super-smoother/assets/s01.json
    notes/indicators/john-ehlers/super-smoother/assets/s01.svg
    notes/indicators/john-ehlers/super-smoother/assets/s02.html
    notes/indicators/john-ehlers/super-smoother/assets/s02.json
    notes/indicators/john-ehlers/super-smoother/assets/s02.svg
    notes/indicators/john-ehlers/super-smoother/assets/step-up.csv
    notes/indicators/john-ehlers/super-smoother/assets/step-up.json
    ✓ • 0ms

## Activity

    $ curl -LsS --max-time 15 https://store.traders.com/january2014.html | sed 's/</\n</g' | rg -i 'predictive|traders.?.? tips|jan(ua)?ry 2014|tips.*2014|Ehlers' | cut -c1-250 | head -14; curl -LsS --max-time 15 'https://api.crossref.org/works/10.1002/9781118728611.ch3' | python3 -c 'import json,sys; data=json.load(sys.stdin)["message"];print({key:data.get(key) for key in ["title","author","container-title","issued","page"]})'; curl -LsS --max-time 15 'https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8' | rg -i 'ISBN|2004|Cutting-Edge DSP' | head -7 | cut -c1-210
    <title>Chapter 1 (January 2014)
    </a> &gt; Chapter 1 (January 2014)
    <h1 id="section-contenttitle">Chapter 1 (January 2014)
    <img src="https://s.turbifycdn.com/aah/traderscom/stocks-commodities-v-32-1-16-25-predictive-and-successful-indicators-by-john-f-ehlers-phd-24.gif" width="76" height="100" border="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 32:1 (16-25)
    <a href="stcov321pran.html" title="Stocks &amp; Commodities V. 32:1 (16-25): Predictive And Successful Indicators by John F. Ehlers, PhD">Stocks & Commodities V. 32:1 (16-25): Predictive And Successful Indicators by John F. Ehlers, PhD
    {'title': ['Smoothing Filters on Steroids'], 'author': None, 'container-title': ['Cycle Analytics for Traders'], 'issued': {'date-parts': [[2013, 11, 18]]}, 'page': '25-37'}
        <h2>Cutting-Edge DSP Technology to Improve Your Trading</h2></h2>
                            1. Edition March 2004<br/>272 Pages, Hardcover<br/><em>Wiley &amp; Sons Ltd</em>                </p>
                                    ISBN:
    ✓ • 2.02s

## Activity

    $ curl -LsS --max-time 15 'https://store.traders.com/stcov321pran.html' | sed 's/</\n</g' | rg -i '^<title>|^<h1|super.?smoother|By John F' | head -6 | cut -c1-180; curl -LsS --max-time 15 https://store.traders.com/january2014.html | sed 's/</\n</g' | rg -i 'tips|traderstips' | head -6 | cut -c1-200
    <title>Stocks & Commodities V. 32:1 (16-25): Predictive And Successful Indicators by John F. Ehlers, PhD
    </a> &gt; Stocks & Commodities V. 32:1 (16-25): Predictive And Successful Indicators by John F. Ehlers, PhD
    <h1 id="item-contenttitle">Stocks & Commodities V. 32:1 (16-25): Predictive And Successful Indicators by John F. Ehlers, PhD
    <img src="https://s.turbifycdn.com/aah/traderscom/stocks-commodities-v-32-1-16-25-predictive-and-successful-indicators-by-john-f-ehlers-phd-27.gif" width="136" height="180" border=
    <div>Predictive And Successful Indicators by John F. Ehlers, PhD
    <script type="text/javascript">var PAGE_ATTRS = {'storeId': 'traderscom', 'itemId': 'stcov321pran', 'isOrderable': '1', 'name': 'Stocks & Commodities V. 32:1 (16-25): Predictive An
    <img src="https://s.turbifycdn.com/aah/traderscom/stocks-commodities-v-32-1-56-60-traders-tips-by-technical-analysis-inc-27.gif" width="76" height="100" border="0" hspace="0" vspace="0" alt="Stocks &a
    <a href="stcov325trti.html" title="Stocks &amp; Commodities V. 32:1 (56-60): Traders� Tips by Technical Analysis Inc.">Stocks & Commodities V. 32:1 (56-60): Traders� Tips by Technical Analysis Inc.
    <div id="ys_promoitem" itemid="stcov325trti" itemcode="V32C01_702TIPS">
    ✓ • 1.27s

## Assistant

The matched EMA has less low-frequency delay, but SS(10) rejects more short-period movement. I’ll document both results and check a shared vector across all five ports.

## Activity

    $ scratch=/tmp/ss-study.3mki0Q; apply_patch <<'PATCH'
        *** Begin Patch
        *** Add File: /tmp/ss-study.3mki0Q/check.json
        +{
        +  "data": {"file":"./check.csv", "type":"scalar", "key":"probe", "delimiter":";", "hasHeader":false},
        +  "indicators": [
        +    {"identifier":"superSmoother","params":{"shortestCyclePeriod":2}},
        +    {"identifier":"superSmoother","params":{"shortestCyclePeriod":10}},
        +    {"identifier":"superSmoother","params":{"shortestCyclePeriod":10.5}}
        +  ]
        +}
        *** Add File: /tmp/ss-study.3mki0Q/check.csv
        +2025-01-01;0.5
        +2025-01-02;1
        +2025-01-03;-1
        +2025-01-04;1
        +2025-01-05;0
        +2025-01-06;0.75
        +2025-01-07;0.75
        +2025-01-08;-0.25
        *** End Patch
        PATCH
        go/istudy "$scratch/check.json" "$scratch/go"; rs/target/debug/istudy "$scratch/check.json" "$scratch/rs"; zig/zig-out/bin/istudy "$scratch/check.json" "$scratch/zig"; (cd ts && node --loader ./loader.js dist/cmd/istudy/main.js "$scratch/check.json" "$scratch/ts"); ls py/cmd/istudy; python3 -B -m py.cmd.istudy "$scratch/check.json" "$scratch/py"; ls "$scratch"/*-data.json
    Success. Updated the following files:
    A /tmp/ss-study.3mki0Q/check.json
    A /tmp/ss-study.3mki0Q/check.csv
    wrote /tmp/ss-study.3mki0Q/go-data.json and /tmp/ss-study.3mki0Q/go-layout.json
    wrote /tmp/ss-study.3mki0Q/rs-data.json and /tmp/ss-study.3mki0Q/rs-layout.json
    wrote /tmp/ss-study.3mki0Q/zig-data.json and /tmp/ss-study.3mki0Q/zig-layout.json
    (node:12) ExperimentalWarning: `--experimental-loader` may be removed in the future; instead use `register()`:
    --import 'data:text/javascript,import { register } from "node:module"; import { pathToFileURL } from "node:url"; register("./loader.js", pathToFileURL("./"));'
    (Use `node --trace-warnings ...` to show where the warning was created)
    wrote /tmp/ss-study.3mki0Q/ts-data.json and /tmp/ss-study.3mki0Q/ts-layout.json
    __init__.py
    __main__.py
    __pycache__
    csv_parser.py
    layout.py
    main.py
    run-me.sh
    settings.json
    settings.py
    study.py
    test_istudy.py
    timezone.py
    wrote /tmp/ss-study.3mki0Q/py-data.json and /tmp/ss-study.3mki0Q/py-layout.json
    /tmp/ss-study.3mki0Q/fr01-data.json
    /tmp/ss-study.3mki0Q/fr01-long-data.json
    /tmp/ss-study.3mki0Q/fr02-data.json
    /tmp/ss-study.3mki0Q/fr02-long-data.json
    /tmp/ss-study.3mki0Q/go-data.json
    /tmp/ss-study.3mki0Q/py-data.json
    /tmp/ss-study.3mki0Q/rs-data.json
    /tmp/ss-study.3mki0Q/s01-data.json
    /tmp/ss-study.3mki0Q/s02-data.json
    /tmp/ss-study.3mki0Q/ts-data.json
    /tmp/ss-study.3mki0Q/zig-data.json
    ✓ • 928ms

## Activity

    $ cd /tmp/ss-study.3mki0Q && python3 -B - <<'PY'
        import json
        for language in ('go','ts','py','rs','zig'):
            series=json.load(open(language+'-data.json'))['series'];print(language,series.keys())
            if language=='go':baseline=series
            for key in baseline:
                if key=='probe':continue
                actual,expected=series[key]['data'],baseline[key]['data'];assert len(actual)==len(expected)==8
                assert all(row['time']==other['time'] and (row['value'] is None)==(index<2) for index,(row,other) in enumerate(zip(actual,expected)))
                error=max(abs(row['value']-other['value']) for row,other in zip(actual[2:],expected[2:]));print(key,error);assert error<1e-13
        PY
    go dict_keys(['probe', 'ss-2', 'ss-10', 'ss-10-5'])
    ss-2 0.0
    ss-10 0.0
    ss-10-5 0.0
    ts dict_keys(['probe', 'ss-2', 'ss-10', 'ss-10-5'])
    ss-2 5.551115123125783e-17
    ss-10 0.0
    ss-10-5 0.0
    py dict_keys(['probe', 'ss-2', 'ss-10', 'ss-10-5'])
    ss-2 5.551115123125783e-17
    ss-10 0.0
    ss-10-5 0.0
    rs dict_keys(['probe', 'ss-2', 'ss-10', 'ss-10-5'])
    ss-2 5.551115123125783e-17
    ss-10 0.0
    ss-10-5 0.0
    zig dict_keys(['probe', 'ss-2', 'ss-10', 'ss-10-5'])
    ss-2 5.551115123125783e-17
    ss-10 0.0
    ss-10-5 0.0
    ✓ • 0ms

## Activity

    $ curl -LsS --max-time 15 'https://store.traders.com/stcov325trti.html' | sed 's/</\n</g' | rg -ia '^<title>|^<h1|AmiBroker|Ehlers|Predictive|Technical Analysis Inc\.' | head -9 | cut -c1-230; curl -LsS --max-time 15 'https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cycle-analytics-for-traders-978-1-118-72851-2' | rg -i 'title>|Ehlers|Smoothing Filters|2013' | head -7 | cut -c1-180
    <title>Stocks & Commodities V. 32:1 (56-60): Traders� Tips by Technical Analysis Inc.
    </a> &gt; Stocks & Commodities V. 32:1 (56-60): Traders� Tips by Technical Analysis Inc.
    <h1 id="item-contenttitle">Stocks & Commodities V. 32:1 (56-60): Traders� Tips by Technical Analysis Inc.
    <img src="https://s.turbifycdn.com/aah/traderscom/stocks-commodities-v-32-1-56-60-traders-tips-by-technical-analysis-inc-26.gif" width="136" height="180" border="0" hspace="0" vspace="0" alt="Stocks &amp; Commodities V. 32:1 (56-6
    <div>Traders� Tips by Technical Analysis Inc.
    the focus is mainly John Ehlers�
    article in this issue, �Predictive
    <br />Code for TradeStation is already provided in Ehlers�
    <script type="text/javascript">var PAGE_ATTRS = {'storeId': 'traderscom', 'itemId': 'stcov325trti', 'isOrderable': '1', 'name': 'Stocks & Commodities V. 32:1 (56-60): Traders Tips by Technical Analysis Inc.', 'salePrice': '3.95',
        <title>Wiley-VCH - Cycle Analytics for Traders + Downloadable Software</title>
        <p class="author">Ehlers, John F.</p><p class="series">Wiley Trading Series</p>    <div class="row productrow">
    Chapter 3 Smoothing Filters on Steroids 25<br />
                                John F. Ehlers worked as an electrical engineer at one of the largest aerospace companies in the industry before retiring as a senior engineering fellow. A graduate of the U
    ✓ • 1.09s

## Assistant

The five ports agreed within 6 × 10⁻¹⁷ on the test vector. I’ll write the entry, appendices and bibliography now.

## Activity

    file changes: Completed · 2 changes
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/super-smoother/readme.md
    # Ehlers’ Super Smoother (SS)
    
    The **Super Smoother** estimates the current level of a sampled series. It averages the latest two observations, then combines that average with its two previous outputs. Applied to closing prices, it produces one line in price units, available at each close after initialization. Later observations do not revise earlier values.
    
    This is John F. Ehlers’ fixed, two-pole **SuperSmoother** with a two-sample input average. It is a low-pass filter: slow movements pass through relatively unchanged, while rapid fluctuations shrink. An exactly alternating component disappears in steady state. The line can continue rising after price has turned down, or even exceed a new level that price has never crossed.
    
    ## History and development
    
    Two filters appear under almost the same name. In *Cybernetic Analysis for Stocks and Futures*, Ehlers (2004, chap. 13, Figure 13.8) fed the current price directly into a two-pole recursive filter. His example used the midpoint of the high and low and a period of 15. The same chapter also described a three-pole design.
    
    In *Cycle Analytics for Traders*, Ehlers (2013, chap. 3, Equation 3-3) retained the two feedback terms but replaced the current price with the mean of two consecutive prices. This modification cancels the fastest alternating movement representable by regularly sampled data. It costs half a sample of delay. The **input average**, rather than the choice of 10 or 15, distinguishes the two equations.
    
    Ehlers (2014, Figure 1 and the SuperSmoother code sidebar) used closing prices and a ten-bar setting to illustrate the trade-off between noise attenuation and lag. The comparison here uses that version. It is neither the earlier direct-input filter nor an adaptive filter that changes its coefficients as prices arrive.
    
    ## Purpose and trading applications
    
    A price chart and its smoothed line answer different questions. Price records the latest observation. The line shows how much of that observation survives when combined with recent history. Comparing several settings helps distinguish a brief fluctuation from a move that lasts long enough to affect all three estimates.
    
    ![The three lines follow the morning decline, but the longest setting turns last near the low.](assets/s01.svg)
    
    *Figure 1. ANT one-minute closing prices in the [shared trade dataset](../../shared/data/ant.csv), December 11, 2026, 09:15–16:15 local clock time. Price is blue; SS(5) has short dashes, SS(10) is solid green and SS(20) has long dashes. The chart retains 2,048 observations and processes earlier records before that window.* [Interactive chart](assets/s01.html) · [Settings](assets/s01.json)
    
    Two intervals near the open illustrate why the direction of the line needs context. Values are rounded only for display.
    
    | Local time | Price | SS(5) | SS(10) | SS(20) |
    |---|---:|---:|---:|---:|
    | 09:30 | 119.42 | 118.20 | 117.96 | 118.11 |
    | 09:32 | 117.89 | 118.91 | 118.59 | 118.28 |
    | 09:38 | 114.89 | 115.02 | 115.74 | 117.08 |
    | 09:41 | 115.36 | 115.07 | 114.93 | 115.86 |
    
    **A sustained move.** From 09:32 to 09:38 the price fell by 3.00. All three estimates declined. At 09:38 the shortest setting was only 0.13 above price, while the longest was still 2.19 above it. A trader using SS(20) as the local price level would see a much larger displacement from that level.
    
    **A misleading slope.** From 09:30 to 09:32 the price fell by 1.53, yet SS(10) rose by 0.63. The price had just jumped from 117.60 at 09:29 to 119.42. The filter was still responding to that jump. At 09:41 the opposite occurred: price had recovered from the low while SS(10) and SS(20) were still falling. A slope or a crossing alone cannot establish that a reversal will persist.
    
    The output can also serve as the input to another indicator. For example, a rate of change computed from smoothed prices measures changes in the estimated level. It cannot report the full size of a one-sample move that the smoother has already attenuated.
    
    ## Intuition
    
    Ehlers (2014) described a design inspired by inductors and capacitors. In a damped electrical circuit, energy can pass between magnetic and electric storage while resistance dissipates it. After a voltage change, the measured voltage can pass its final value, reverse and settle, even when the driving voltage has stopped changing.
    
    Here the input plays the role of the drive. Two stored outputs carry the history of the response. The feedback coefficients determine how rapidly a disturbance decays and when its contribution changes sign. Figure 2 shows the calculation, not an electrical schematic.
    
    ![Two delayed internal results feed back into a sum with the scaled mean of adjacent inputs.](assets/filter-structure.svg)
    
    *Figure 2. Signal flow for one accepted observation. Each delay stores one sample. The feedback path takes its value before the decision to report an output.*
    
    The input average does a different job. It preserves a constant, trails a steady ramp by half a sample and cancels equal deviations of opposite sign. The highlighted pairs in Figure 3 show that the result belongs to the **later** observation: no future price is needed.
    
    ![A pair of 3 and 4 gives 3.5, while minus one and plus one give zero.](assets/nyquist-cancellation.svg)
    
    *Figure 3. Adjacent means before feedback. The first column on the right is empty because the diagram uses only pairs present in the six displayed inputs. The streaming filter supplies its own initial history.*
    
    The alternating sequence and a sequence of zeros have the same pairwise averages. Once the effect of initialization has decayed, the output cannot distinguish them. A quiet line therefore need not mean a quiet market. Likewise, the apparent inertia after a jump belongs to the filter; the price need not have any physical tendency to continue moving.
    
    ## Parameters
    
    The factory identifier is `superSmoother`. The only mathematical control, `shortestCyclePeriod` ($L$), is a finite real number of samples, at least 2. Its default is 10. Fractional values such as 10.5 change the coefficients without rounding. The research notation `period` refers to this same quantity.
    
    The setting describes a **cycle duration**, not the number of observations retained or a sharp boundary between cycles that survive and cycles that disappear. Increasing $L$ moves the transition toward longer cycles. Figures 1, 4 and 5 use 5, 10 and 20 to show the effect of doubling it. The short setting is a comparison, not Ehlers’ recommendation. Even the valid boundary $L=2$ cannot pass a two-sample alternation: the input average always cancels it.
    
    The filter accepts a scalar. For a bar, quote or trade, `barComponent`, `quoteComponent` and `tradeComponent` select that scalar. The respective defaults are close, bid–ask midpoint and trade price. Figure 1 uses trade price. A sample means one accepted observation, not necessarily one minute of elapsed time.
    
    ## Mathematical formulation
    
    Let $t$ count accepted samples from zero, $x_t$ be the selected input and $y_t$ the internal filtered value. For a fixed $L$, compute a rotation angle $\beta$ in radians and a decay factor $a$ once:
    
    $$
    \beta=\frac{\sqrt{2}\pi}{L},\qquad a=e^{-\beta}.
    $$
    
    The two feedback coefficients describe a damped oscillation. Their sum determines how much of a constant input the feedback supplies. The remaining weight must come from the input, so
    
    $$
    c_2=2a\cos\beta,\qquad c_3=-a^2,\qquad c_1=1-c_2-c_3.
    $$
    
    For each new sample, form the adjacent mean $m_t$ and then the output:
    
    $$
    \begin{aligned}
    m_t&=\frac{x_t+x_{t-1}}{2},\\
    y_t&=c_1m_t+c_2y_{t-1}+c_3y_{t-2}.
    \end{aligned}
    $$
    
    Use both **old** output values before shifting the history. Retain $x_t$, $y_t$ and $y_{t-1}$ for the next calculation. The work and storage per update do not grow with $L$. The negative coefficient $c_3$ means the result need not lie between the inputs, unlike an average with nonnegative weights.
    
    For a constant $x_t=C$ with both previous outputs equal to $C$, substitution gives $y_t=(c_1+c_2+c_3)C=C$. This explains the normalization. [Appendix A](#appendix-a-from-analog-poles-to-the-digital-recurrence) derives the feedback coefficients and shows why disturbances decay.
    
    ### Initialization and missing observations
    
    At the first finite input set $x_{-1}=y_{-1}=y_{-2}=x_0$. Evaluate the equation even at $t=0$ and $t=1$. Store those results but return a missing value (`NaN`) for both. The third accepted sample, $t=2$, produces the first visible value for every period. **Available does not mean settled.** A long-period setting can still reflect the seed many samples later.
    
    A missing input (`NaN`) returns `NaN` without changing history, the last valid result or the count. The next finite sample is adjacent to the preceding finite one for this calculation. Zero and negative finite inputs are valid. Infinite inputs are rejected before any update. Reset clears the history and count but retains the chosen parameters.
    
    For the first three [reference closes](../../../../ts/indicators/john-ehlers/super-smoother/testdata.ts), 91.500, 94.815 and 94.375, SS(10) first reports **92.7696354780799**. [Appendix C](#appendix-c-initialization-and-numerical-reproduction) works through the hidden values and shows how another seed changes the answer.
    
    ## Step response
    
    An instantaneous rise followed by a flat price separates the filter’s response from any further market movement. The input is 100 at indices 0–127 and 110 at indices 128–383. There is no noise or reset at the jump. All three filters report 100 immediately before it.
    
    ![SS(5) and SS(10) crest before SS(20); all three rise above the constant target of 110.](assets/s02.svg)
    
    *Figure 4. Step from 100 to 110 in input units. The vertical marker is index 128, offset zero. The main pane enlarges the transition; the navigator covers the full record. Dates are synthetic labels. Lines connect discrete observations.* [Interactive chart](assets/s02.html) · [Recipe](assets/step-up.json) · [Settings](assets/s02.json)
    
    At the jump the two input values average to 105, but both feedback values are still 100. The first output is therefore $105c_1+100(c_2+c_3)=100+5c_1$. Every setting responds at offset zero, even though SS(20) initially moves less than 4% of the way to the target.
    
    The table uses $k=t-128$. The 10% and 90% columns give the first offsets at or above 101 and 109. Rise time is their difference. Settling is the earliest offset from which every remaining output through $k=255$ stays within 0.20 of 110, or 2% of the jump.
    
    | Filter | Output at 0 | 10% | 90% | Rise time | Peak (offset) | Overshoot | Settled from |
    |---|---:|---:|---:|---:|---:|---:|---:|
    | SS(5) | 103.253 | 0 | 2 | 2 | 110.411 (3) | 4.11% | 4 |
    | SS(10) | 101.266 | 0 | 4 | 4 | 110.431 (6) | 4.31% | 9 |
    | SS(20) | 100.395 | 1 | 8 | 7 | 110.431 (13) | 4.31% | 19 |
    
    Overshoot is the excess above 110 divided by the **ten-unit change**, not by the final price. No output fell below the starting level after the jump. After their peaks the three lines dipped to 109.9818, 109.9815 and 109.9814 at offsets 6, 13 and 27 respectively. Those small dips below the target are easier to measure in the arrays than to see in the chart. All final errors were below $2\times10^{-13}$ input units.
    
    For a settled linear filter, let $h_j$ denote its response to a unit impulse at offset $j$. A step is a sequence of such impulses, so the change at offset $k$ is $10\sum_{j=0}^k h_j$. The sum tends to one, but here it first exceeds one. Negative later contributions bring it back down. SS(20) takes much longer than SS(5) to settle without materially reducing the peak excursion. A longer period does not guarantee less overshoot.
    
    ## Frequency response
    
    The step tests an abrupt change. A sinusoid tests how much of a repeated movement survives and how far its peaks shift. Let $T$ be the input cycle duration in samples, distinct from the coefficient setting $L$. A one-sample delay multiplies a sinusoid by $z^{-1}$, where $z=e^{i\omega}$ and $\omega=2\pi/T$. Substituting the delays into the recurrence and collecting the output terms gives the transfer function
    
    $$
    H(z)=\frac{(c_1/2)(1+z^{-1})}{1-c_2z^{-1}-c_3z^{-2}}.
    $$
    
    At zero frequency ($z=1$), numerator and denominator both equal $c_1$: constant levels pass unchanged. At the Nyquist frequency, one half-cycle per sample ($z=-1$), the numerator is zero. This cancellation is exact in steady state. The remaining response to an alternation switched on at a particular instant is a decaying transient.
    
    ![At eight samples per cycle the short setting retains most of the oscillation and the longest setting removes most of it.](assets/fr01.svg)
    
    *Figure 5. Amplitude in decibels relative to the first Fourier bin and wrapped phase in degrees for SS(5), SS(10) and SS(20). Period increases to the right on a logarithmic scale. The leftmost point is near, not at, Nyquist.* [Interactive chart](assets/fr01.html) · [Settings](assets/fr01.json)
    
    At an eight-sample period, Fourier bin 128 of 1,024, the three measured amplitudes were −0.86, −5.61 and −16.27 dB. In input units a sinusoid of amplitude one leaves approximately 0.906, 0.524 and 0.154 respectively. The corresponding phases were −39.83°, −88.54° and −125.23°. SS(10) thus retains about half the amplitude and shifts the cycle by almost a quarter turn.
    
    The **half-power period** is where amplitude first falls to $1/\sqrt{2}$ of its zero-frequency value as frequency increases. Solving the digital response gives 5.374, 10.170 and 20.083 samples. These are close to the settings but not identical. At exactly ten samples SS(10) is already at −3.16 dB rather than −3.01 dB.
    
    Delay also depends on what is being measured. The phase delay of a ten-sample sinusoid through SS(10) is 2.075 samples. The group delay near zero frequency, which also describes the eventual lag on a steady ramp, is 1.825 samples. Neither is the six-sample offset of the step peak. Ehlers’ approximate lag comparisons (2013, chap. 3, “SuperSmoother Filter Applications”) should not be read as a maximum delay for every frequency. [Appendix B](#appendix-b-amplitude-phase-and-group-delay) derives these distinctions.
    
    ### Comparison with other smoothers
    
    Ehlers (2013, chap. 3) compared SS(10) with a five-sample simple moving average (SMA). Figure 6 retains that comparison and adds an exponential moving average (EMA) matched to the **actual half-power frequency** of SS(10). Matching one point makes the cutoff comparable without assuming the remaining responses coincide.
    
    ![The exponential average has less phase shift at long periods but attenuates short periods less. The simple mean has two deep notches.](assets/fr02.svg)
    
    *Figure 6. SS(10), SMA(5) and EMA with smoothing factor 0.4506554341. Same axes and normalization as Figure 5. The sharp phase changes at the SMA notches do not represent usable delay measurements.* [Interactive chart](assets/fr02.html) · [Settings](assets/fr02.json)
    
    | Filter | Half-power period (samples) | Low-frequency delay (samples) | Gain at 4 samples (dB) | Gain at 2 samples (dB) |
    |---|---:|---:|---:|---:|
    | SS(10) | 10.170 | 1.825 | −17.21 | Exact zero amplitude |
    | SMA(5) | 11.092 | 2.000 | −13.98 | −13.98 |
    | Matched EMA | 10.170 | 1.219 | −8.07 | −10.73 |
    
    The table uses the analytical response relative to constant input. At a four-sample period SS(10) attenuates about 9.15 dB more than the matched EMA. **The EMA has less low-frequency delay**, by about 0.61 samples. Rejecting more short-period movement and responding earlier to a slow change are different objectives.
    
    The SMA cancels cycles of exactly 5 and 2.5 samples because its five terms span whole cycles. Between those zeros some shorter movements reappear. At a five-sample period the SMA rejects the entire sinusoid, whereas SS(10) passes about 22% of its amplitude. No filter in the comparison dominates at every period.
    
    ## Interpretation and limitations
    
    - **Slope and displacement.** A rising line can reflect an earlier jump. A price below the filter can reflect a declining market, lag after a turn or overshoot after a rise. Figure 4 produces a crossing without a single price reversal.
    - **Sampling.** The two-sample zero rejects alternation in the recorded series. Once sampling has made a higher-frequency movement indistinguishable from a slower one, smoothing cannot recover the original movement. Changing the sampling interval changes the elapsed duration represented by $L$.
    - **History.** Two hidden outputs are an availability rule, not a measure of settling. Comparisons started at different dates can disagree near their beginnings. At extremely large $L$, subtraction in $1-c_2-c_3$ can also lose numerical precision.
    - **Further processing.** Cascading two fixed linear filters multiplies their gains and adds their phases. A nonlinear downstream indicator needs its own test. Neither the filtered series nor this single market session establishes the profitability of a rule based on it.
    
    ## References
    
    [BibTeX](references.bib)
    
    Ehlers, J. F. (2004). *Cybernetic analysis for stocks and futures: Cutting-edge DSP technology to improve your trading*. Wiley. [Publisher catalog](https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8)
    
    Ehlers, J. F. (2013). *Cycle analytics for traders: Advanced technical trading concepts*. Wiley. [https://doi.org/10.1002/9781118728611](https://doi.org/10.1002/9781118728611)
    
    Ehlers, J. F. (2014, January). Predictive and successful indicators. *Technical Analysis of Stocks & Commodities, 32*(1), 16–25. [Article record](https://store.traders.com/stcov321pran.html)
    
    Technical Analysis, Inc. (2014, January). Traders’ tips. *Technical Analysis of Stocks & Commodities, 32*(1), 56–60. [Issue record](https://store.traders.com/stcov325trti.html) · [Online listings](https://www.traders.com/Documentation/FEEDbk_docs/2014/01/TradersTips.html)
    
    ## Appendix A. From analog poles to the digital recurrence
    
    The analog prototype explains the choice of poles, not the entire digital filter. With one sample as the time unit and $\omega_c=2\pi/L$, a second-order Butterworth low-pass has transfer function
    
    $$
    H_a(s)=\frac{\omega_c^2}{s^2+\sqrt{2}\,\omega_c s+\omega_c^2}.
    $$
    
    The roots of the denominator are $s_\pm=-\beta\pm i\beta$. A free mode $e^{st}$ advances by a factor $e^s$ per sample. The sampled modes therefore have factors $p_\pm=a e^{\pm i\beta}$, where $a=e^{-\beta}$. Multiplying the two factors of the digital denominator gives
    
    $$
    \begin{aligned}
    (1-p_+z^{-1})(1-p_-z^{-1})
    &=1-2a\cos\beta\,z^{-1}+a^2z^{-2}\\
    &=1-c_2z^{-1}-c_3z^{-2}.
    \end{aligned}
    $$
    
    For every permitted finite $L$, $0<a<1$ in exact arithmetic. Both poles are inside the unit circle, so the effect of any initial discrepancy decays with an envelope proportional to $a^t$. Larger $L$ brings $a$ closer to one. That is why the longer settings in Figure 4 take more samples to settle.
    
    The pole calculation does not choose the numerator. Giving the direct-input version constant gain one requires the numerator $c_1=1-c_2-c_3$. Multiplying by $(1+z^{-1})/2$ preserves that gain and supplies the extra zero in Equation 3-3. Multiplying the resulting transfer equation by its denominator and replacing each delay by the corresponding past observation recovers the [streaming recurrence](#mathematical-formulation).
    
    ## Appendix B. Amplitude, phase and group delay
    
    Write $D(\omega)=1-c_2e^{-i\omega}-c_3e^{-2i\omega}$. Factoring the input mean gives
    
    $$
    \frac{1+e^{-i\omega}}{2}=e^{-i\omega/2}\cos(\omega/2).
    $$
    
    For $0\leq\omega<\pi$, the cosine is positive. The mean contributes a phase of $-\omega/2$ and therefore half a sample of delay. At $\pi$ its amplitude vanishes and phase is undefined. For the complete filter,
    
    $$
    \begin{aligned}
    \lvert H\rvert^2&=\frac{c_1^2\cos^2(\omega/2)}{\lvert D(\omega)\rvert^2},\\
    \phi(\omega)&=-\omega/2-\arg D(\omega).
    \end{aligned}
    $$
    
    Phase delay $-\phi/\omega$ measures a sinusoid’s shift. Group delay $-d\phi/d\omega$ describes the shift of a narrow band of nearby frequencies. Take phase continuously where the response is nonzero. Since $D(0)=c_1$ and $D'(0)=i(c_2+2c_3)$, the identity $d\arg D/d\omega=\operatorname{Im}(D'/D)$ gives
    
    $$
    \tau(0)=\frac12+\frac{c_2+2c_3}{c_1}.
    $$
    
    The same expression follows without complex numbers. Substitute a ramp $x_t=t$ and its settled output $y_t=t-\tau$ into the recurrence. The terms in $t$ cancel, leaving $c_1\tau=c_1/2+c_2+2c_3$. For SS(5), SS(10) and SS(20) the resulting delays are 0.777, 1.825 and 4.039 samples.
    
    ### Matching the comparison filters
    
    Solve $\lvert H\rvert^2=1/2$ for the first positive crossing. Bisection on $[0,\pi]$ for SS(10) gives $\omega_h/(2\pi)=0.0983266410$ cycles per sample. For the EMA, $y_t=\alpha x_t+(1-\alpha)y_{t-1}$, so
    
    $$
    \lvert H_{\mathrm{EMA}}\rvert^2=
    \frac{\alpha^2}{\alpha^2+2(1-\alpha)(1-\cos\omega)}.
    $$
    
    Setting this to one half at $\omega_h$ and writing $d=1-\cos\omega_h$ gives the positive root $\alpha=\sqrt{d^2+2d}-d=0.45065543409703324$. The EMA’s ramp delay is $(1-\alpha)/\alpha$. For the SMA, average the five factors $e^{-ij\omega}$ for $j=0,\ldots,4$. The average age is two samples. Solve for its half-power point between zero and its first null at $2\pi/5$.
    
    ### Reading the Fourier grid
    
    For Figures 5 and 6, `ifres` primes each filter with zeros, then records an impulse of 1,000 followed by zeros for a total of $N=1024$ samples. SS requires three zero updates to become primed. The transform uses bins $k=1,\ldots,511$; neither zero frequency nor Nyquist is included. Amplitude in decibels is $20\log_{10}(\lvert H_k\rvert/\lvert H_1\rvert)$, not a ratio to an observed constant input.
    
    The viewer maps the last retained bin to a displayed period of two, so its labels use $1022/k$ rather than the exact $1024/k$. For example, bin 128 is exactly eight samples per cycle. At bin 511 SS(10) measures −70.39 dB, not the theoretical zero at bin 512. The SMA zeros also lie between bins. Phase through a null has no interpretation.
    
    Across the plotted series the computed amplitudes agreed with the analytical responses normalized to bin 1 within $10^{-9}$ dB. Repeating with 2,048 samples and comparing equal frequencies after removing the different first-bin reference gave the same bound. The curves describe the filters, not the frequency content of ANT prices.
    
    ## Appendix C. Initialization and numerical reproduction
    
    For $L=10$, the coefficients rounded for display are $c_1=0.253194801612$, $c_2=1.158045899831$ and $c_3=-0.411240701443$. Use unrounded values for the calculation. The printed EasyLanguage examples use degree-based cosines and approximate constants; the library uses radians, $\sqrt{2}$ and $\pi$.
    
    | Index | Input | Adjacent mean | Internal result | Reported result |
    |---:|---:|---:|---:|---:|
    | 0 | 91.500 | 91.5000 | 91.500000 | Missing |
    | 1 | 94.815 | 93.1575 | 91.919670 | Missing |
    | 2 | 94.375 | 94.5950 | 92.769635 | 92.769635 |
    
    At index 1 the feedback still represents 91.500, so $y_1=91.500+c_1(93.1575-91.500)$. At index 2, $y_2=c_1(94.595)+c_2y_1+c_3(91.500)$. Hiding $y_1$ does not remove it from this equation.
    
    Tomasz Janeczko’s AmiBroker listing in *Traders’ Tips* (Technical Analysis, Inc., 2014, “AmiBroker” section) starts its loop at index 2 with the first two finite prices in the output array. Holding the coefficients fixed and substituting 94.815 for $y_1$ raises the third result to 96.122560. This difference comes from the seed alone, not from rounding the coefficients. The [TypeScript implementation](../../../../ts/indicators/john-ehlers/super-smoother/super-smoother.ts) and [Go implementation](../../../../go/indicators/johnehlers/supersmoother/supersmoother.go) use the hidden-history convention described here.
    
    ### Rebuilding the figures
    
    From the repository root, build the Go tools and regenerate the deterministic step and charts. The checked-in CSV is sufficient for rerunning the chart command alone.
    
    ```sh
    (cd go && go build ./cmd/istudy && go build ./cmd/ifres)
    assets=notes/indicators/john-ehlers/super-smoother/assets
    node notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs "$assets/step-up.json" "$assets/step-up.csv"
    bash "$assets/run.sh" --svg
    ```
    
    The export requires Node.js, a resolvable Playwright package and its Chromium build. Omit `--svg` to build only the four standalone HTML viewers. Figures 2 and 3 are original standalone SVG diagrams. To inspect numerical values, run `go/istudy` or `go/ifres` with the corresponding settings file and a temporary output prefix; the tools write separate data and layout JSON files.
    Add: /home/dev/repos/chi/zpano/notes/indicators/john-ehlers/super-smoother/references.bib
    @book{ehlers2004cybernetic,
      author    = {Ehlers, John F.},
      title     = {Cybernetic Analysis for Stocks and Futures: Cutting-Edge {DSP} Technology to Improve Your Trading},
      year      = {2004},
      publisher = {Wiley},
      series    = {Wiley Trading},
      isbn      = {9780471463078},
      url       = {https://www.wiley-vch.de/en/areas-interest/finance-economics-law/cybernetic-analysis-for-stocks-and-futures-978-0-471-46307-8},
      urldate   = {2026-12-30},
      note      = {Chapter 13, Figure 13.8: two-pole direct-input version}
    }
    
    @book{ehlers2013cycle,
      author    = {Ehlers, John F.},
      title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
      year      = {2013},
      publisher = {Wiley},
      series    = {Wiley Trading},
      isbn      = {9781118728611},
      doi       = {10.1002/9781118728611},
      url       = {https://doi.org/10.1002/9781118728611},
      note      = {Chapter 3, Smoothing Filters on Steroids, pp. 25--37, Equation 3-3}
    }
    
    @article{ehlers2014predictive,
      author  = {Ehlers, John F.},
      title   = {Predictive and Successful Indicators},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2014},
      month   = jan,
      volume  = {32},
      number  = {1},
      pages   = {16--25},
      url     = {https://store.traders.com/stcov321pran.html},
      urldate = {2026-12-30}
    }
    
    @article{traderstips2014january,
      author  = {{Technical Analysis, Inc.}},
      title   = {Traders' Tips},
      journal = {Technical Analysis of Stocks \& Commodities},
      year    = {2014},
      month   = jan,
      volume  = {32},
      number  = {1},
      pages   = {56--60},
      url     = {https://store.traders.com/stcov325trti.html},
      urldate = {2026-12-30},
      note    = {Online supplement: {AmiBroker} section by Tomasz Janeczko, {SuperSmoother} function}
    }

## Assistant

The entry is written. I’ll check the equations, links, bibliography and reproducibility of the saved assets.

## Activity

    $ entry=notes/indicators/john-ehlers/super-smoother; git status --short; git diff --check; git ls-files --others --exclude-standard "$entry" | wc -l; rg -l '/home/dev/|/tmp/ss-study|/tmp/tmp\.' "$entry"; node notes/indicators/shared/skills/indicator-description/scripts/generate-synthetic.cjs "$entry/assets/step-up.json" /tmp/ss-study.3mki0Q/step-check.csv && cmp "$entry/assets/step-up.csv" /tmp/ss-study.3mki0Q/step-check.csv; cd "$entry" && bash -n assets/run.sh && node <<'JS'
        const fs=require('node:fs');const katex=require('/home/dev/.vscode-server/bin/5333c1dd678257d8b3d71cbd683e0923ad2d3d0d/node_modules/katex'); const assert=require('node:assert/strict');const text=fs.readFileSync('readme.md','utf8');const blocks=[...text.replace(/```[\s\S]*?```/g,'').matchAll(/\$\$([\s\S]*?)\$\$|\$([^$\n]+)\$/g)]; for(const block of blocks) katex.renderToString(block[1]??block[2],{displayMode:!!block[1],throwOnError:true,strict:'error'});console.log('KaTeX render OK:',blocks.length);const headings=[...text.matchAll(/^## (.*)$/gm)].map(match=>'#'+match[1].toLowerCase().replace(/\./g,'').replaceAll(' ','-'));for (const match of text.matchAll(/\]\(([^)]+)\)/g)){const dest=match[1];if(dest.startsWith('http')) continue;if(dest.startsWith('#'))assert(headings.includes(dest),dest);else assert(fs.existsSync(dest),dest);}console.log('All local links and anchors OK');const bib=fs.readFileSync('references.bib','utf8');const keys=[...bib.matchAll(/@\w+\{([^,]+),/g)].map(match=>match[1]);assert.equal((bib.match(/{/g)??[]).length,(bib.match(/}/g)??[]).length);assert.equal(new Set(keys).size,4);console.log('BibTeX keys:',keys);for(const name of ['s01','s02','fr01','fr02'])for(const ext of ['json','html','svg'])assert(fs.statSync('assets/'+name+'.'+ext).size>0)
        JS
        python3 -B - <<'PY'
        from pathlib import Path
        from xml.etree import ElementTree as tree
        for path in Path('assets').glob('*.svg'):
            root=tree.parse(path).getroot();print(path.name,root.get('viewBox'),len(list(root.iter('{http://www.w3.org/2000/svg}text'))))
        PY
        which bibtex || true; rg -n '[ \t]+$' readme.md references.bib assets/{*.json,run.sh,filter-structure.svg,nyquist-cancellation.svg}
    ?? codex-session-01a2c85f-6fe7-7143-b40a-2eebcd822eb6.md
    ?? notes/indicators/john-ehlers/super-smoother/
    19
    /tmp/ss-study.3mki0Q/step-check.csv: Step (scalar, 384 samples, day1), step(100[128] ➜ 110[256])
    KaTeX render OK: 105
    node:internal/assert/utils:146
      throw error;
      ^
    
    AssertionError [ERR_ASSERTION]: #appendix-b-amplitude-phase-and-group-delay
        at [stdin]:1:764
        at runScriptInThisContext (node:internal/vm:219:10)
        at node:internal/process/execution:485:12
        at [stdin]-wrapper:6:24
        at runScriptInContext (node:internal/process/execution:483:60)
        at evalFunction (node:internal/process/execution:317:30)
        at evalTypeScript (node:internal/process/execution:329:3)
        at node:internal/main/eval_stdin:51:5
        at Socket.<anonymous> (node:internal/process/execution:239:5)
        at Socket.emit (node:events:526:24) {
      generatedMessage: false,
      code: 'ERR_ASSERTION',
      actual: false,
      expected: true,
      operator: '==',
      diff: 'simple'
    }
    
    Node.js v26.13.0
    s02.svg 0 0 1416 509 58
    filter-structure.svg 0 0 1040 420 20
    nyquist-cancellation.svg 0 0 1040 400 32
    fr02.svg 0 0 1416 492 55
    s01.svg 0 0 1416 529 38
    fr01.svg 0 0 1416 492 55
    ✗ (1) • 186ms

## Reasoning

I'm thinking about improving the bibliography by adding a missing comma and working on the digital ISBN note. It might also help to focus on verified catalog links while omitting unverified ones for clarity.

## Activity

    $ cd notes/indicators/john-ehlers/super-smoother && node <<'JS'
        const fs=require('node:fs');const assert=require('node:assert/strict');const text=fs.readFileSync('readme.md','utf8');const headings=[...text.matchAll(/^## (.*)$/gm)].map(match=>'#'+match[1].toLowerCase().replace(/[^a-z0-9 -]/g,'').replaceAll(' ','-'));for (const match of text.matchAll(/\]\(([^)]+)\)/g)){const dest=match[1];if(dest.startsWith('http')) continue;if(dest.startsWith('#'))assert(headings.includes(dest),dest);else assert(fs.existsSync(dest),dest);}console.log('All local links and anchors OK');const bib=fs.readFileSync('references.bib','utf8');const keys=[...bib.matchAll(/@\w+\{([^,]+),/g)].map(match=>match[1]);assert.equal((bib.match(/{/g)??[]).length,(bib.match(/}/g)??[]).length);assert.equal(new Set(keys).size,4);console.log('BibTeX keys:',keys);for(const name of ['s01','s02','fr01','fr02'])for(const ext of ['json','html','svg'])assert(fs.statSync('assets/'+name+'.'+ext).size>0);console.log('All chart sets complete');
        JS
        wc -w readme.md; git status --short --untracked-files=all .; rg -n 'chart|assets' ../../shared/skills/indicator-description/references/quality-review.md | tail -2
    All local links and anchors OK
    BibTeX keys: [
      'ehlers2004cybernetic',
      'ehlers2013cycle',
      'ehlers2014predictive',
      'traderstips2014january'
    ]
    All chart sets complete
    3584 readme.md
    ?? assets/filter-structure.svg
    ?? assets/fr01.html
    ?? assets/fr01.json
    ?? assets/fr01.svg
    ?? assets/fr02.html
    ?? assets/fr02.json
    ?? assets/fr02.svg
    ?? assets/nyquist-cancellation.svg
    ?? assets/run.sh
    ?? assets/s01.html
    ?? assets/s01.json
    ?? assets/s01.svg
    ?? assets/s02.html
    ?? assets/s02.json
    ?? assets/s02.svg
    ?? assets/step-up.csv
    ?? assets/step-up.json
    ?? readme.md
    ?? references.bib
    13:- Recalculate a nontrivial value independently from the definition. Verify notation, signs, units, order of updates, seeds, first valid sample, limiting cases, guards and missing inputs. Render the inline and display LaTeX, including tables and appendix references. Match the source variant, settings and equations to the charted implementation.
    19:- From the article directory run `bash assets/run.sh` for the new template, with `--svg` when available. Follow [manual export](indicator-study.md) otherwise. Verify each recipe, input and `include` path. Check every numbered settings stem against a fresh HTML and SVG. Preserve tuned runners and confirm all requested charts are reproducible.
    ✓ • 0ms

## Assistant

Implemented the approved plan in `notes/indicators/john-ehlers/super-smoother/`.

- `readme.md` — complete encyclopedia entry, mathematical derivations, measured results and three appendices.
- `references.bib` — four bibliographic records with corresponding APA 7 citations.
- `assets/` — six SVG figures, four interactive HTML charts, reproducible settings, synthetic data and chart runner.

**Validation:** Focused tests passed in all five languages. Cross-language numerical differences were below `6e-17` on the comparison vector. All 105 mathematical expressions rendered successfully, and all six figures were visually inspected.

Rebuild the charts from the entry directory with `bash assets/run.sh --svg`.

Publication covers were omitted because reuse permissions could not be established. The original source and indicator implementations remain unchanged.
