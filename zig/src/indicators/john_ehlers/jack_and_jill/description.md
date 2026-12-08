# The Jack & Jill Indicator

**Master Reference Documentation for Cross-Language Implementation**

- **Author:** John F. Ehlers
- **Primary Sources:**
  - John F. Ehlers, “A Trend Indicator: The Jack & Jill Indicator,” *Technical Analysis of Stocks & Commodities* (TASC), Vol. 44, No. 12, December 2026.
  - John F. Ehlers, “The Jack & Jill Indicator,” MESA Software technical paper ([The Jack and Jill Indicator.pdf](http://www.mesasoftware.com/papers/The%20Jack%20and%20Jill%20Indicator.pdf)).
  - *Traders' Tips — December 2026*, *Technical Analysis of Stocks & Commodities*, Vol. 44, No. 12, December 2026 (TradeStation EasyLanguage, Wealth-Lab, NinjaTrader, RealTest, TradingView Pine Script v6, NeuroShell Trader, The Zorro Project, Python, thinkorswim).
- **Precursor & Foundational Sources:**
  - John F. Ehlers, “Improved Filter Performance: Adaptive SuperSmoother,” *Technical Analysis of Stocks & Commodities*, Vol. 44, No. 9, September 2026 ([Adaptive SuperSmoother.pdf](https://www.mesasoftware.com/papers/Adaptive%20SuperSmoother.pdf)).
  - John F. Ehlers, *Cybernetic Analysis for Stocks and Futures: Cutting-Edge DSP Technology to Improve Your Trading*, John Wiley & Sons, 2004, Chapter 13: “Super Smoother Filter.”
  - John F. Ehlers, *Cycle Analytics for Traders: Advanced Technical Trading Concepts*, John Wiley & Sons, 2013, Chapter 1: “Unified Filter Theory” and Chapter 3: “Smoothing Filters on Steroids.”
  - John F. Ehlers, *Cybernetic Trading Indicators*, Amazon, 2025.

---

## 1. Basic Principles and Physical Analogies

### 1.1 The "Jack & Jill" Dual-Feedback Trend Model

**The Jack & Jill Indicator** is a dual-line trend direction and trend strength indicator constructed from two opposite closed-loop variants of Ehlers' two-pole **SuperSmoother** digital filter:

1. **Jack (Adaptive SuperSmoother — Negative Period Feedback):**
   Jack measures its own bar-to-bar slope in standard deviations ($\mathrm{ROC}_{\mathrm{Jack}} \in [0, 2]$) and **decreases** its critical period for the next bar according to a quadratic contraction law:
   $$P_{\mathrm{Jack},t} = \max\!\left(2,\; P_0 \left(1 - \frac{1}{2}\mathrm{ROC}_{\mathrm{Jack},t}\right)^2\right) \in \left[2,\; P_0\right]$$
   When prices move rapidly, Jack widens its passband toward the 2-bar Nyquist limit, shedding phase lag so that it hugs the price action tightly. At cyclic peaks, troughs, or consolidations where slope passes through zero ($\mathrm{ROC}_{\mathrm{Jack},t} \to 0$), Jack smoothly relaxes back to the nominal base period $P_0$.

2. **Jill (Contra-Adaptive SuperSmoother — Positive Period Feedback):**
   Jill is computed identically to Jack except that its normalized slope **increases** its critical period for the next bar according to a quadratic expansion law:
   $$P_{\mathrm{Jill},t} = P_0 \left(1 + \frac{1}{2}\mathrm{ROC}_{\mathrm{Jill},t}\right)^2 \in \left[P_0,\; 4 P_0\right]$$
   Whenever cyclic swings attempt to pull Jill up or down, her rising slope automatically lengthens her cutoff period up to $4 P_0$ (quadrupling the nominal smoothing period at a $2\sigma$ slope). Consequently, Jill rejects cyclic oscillations and acts as an ultra-clean low-frequency trend baseline.

3. **Nursery-Rhyme Trend & Oscillator Interpretation:**
   - **Trend Direction from Jill's Slope & Relative Position:** Because Jill has been stripped of almost all cyclic content, the slope of Jill ($\mathrm{Jill}_t - \mathrm{Jill}_{t-1}$) directly reflects the underlying market trend direction. When **Jack is above Jill going up the hill**, the market is in an uptrend; when **Jack is below Jill falling down the hill**, the market is in a downtrend.
   - **Trend Strength & The Jack & Jill Oscillator:** The vertical separation between Jack and Jill measures the vigor of the trend. Plotting their signed difference in a lower subgraph yields the **Jack & Jill Oscillator**:
     $$\mathrm{Osc}_t = \mathrm{Jack}_t - \mathrm{Jill}_t$$
     Values $\mathrm{Osc}_t > 0$ indicate bullish trend regimes, values $\mathrm{Osc}_t < 0$ indicate bearish trend regimes, zero-line crossovers mark trend transitions, and amplitude away from zero quantifies trend strength.

### 1.2 Physical and Control-Systems Analogy

From a nonlinear control-systems perspective, Jack and Jill behave like two coupled second-order mechanical suspensions driven by the same road surface (price $p_t$), each equipped with a velocity sensor ($y_t - y_{t-1}$) and an automatic gain control (AGC) circuit ($\mathrm{RMS}$ over $R = 81$ bars):

- **Automatic Gain Control (Scale Invariance):** Because the first difference of a bounded cyclic component has an approximately zero mean, its Root Mean Square ($\mathrm{RMS}$) over $R = 81$ bars estimates its standard deviation $\sigma$ in native price units. Dividing $|y_t - y_{t-1}|$ by this rolling $\mathrm{RMS}$ renders both feedback loops dimensionless and invariant to asset price level or volatility regime (whether $p_t \approx 1.10$ in FX or $p_t \approx 6000$ in E-mini S&P futures).
- **Jack as an Active Terrain-Following Suspension:** Sensing velocity stiffens Jack's spring constant ($\omega_c \propto 1 / P_{\mathrm{Jack}}$ increases), locking onto genuine directional displacements with near-zero tracking error.
- **Jill as an Active Anti-Roll / Skyhook Damper:** Sensing velocity softens Jill's spring constant ($\omega_c \propto 1 / P_{\mathrm{Jill}}$ decreases), decoupling her mass from cyclical bumps and whipsaws so she glides along the secular elevation profile of the hill.

### 1.3 Why SuperSmoother Replaces the EMA Core

Classical adaptive moving averages (KAMA, VIDYA, One Euro Filter, Alpha-Beta Filter, scalar Kalman Filter) modulate the smoothing factor $\alpha$ of a first-order **Exponential Moving Average (EMA)**:

$$\mathrm{Out}_t = \alpha \cdot \mathrm{In}_t + (1 - \alpha) \cdot \mathrm{Out}_{t-1}$$

Taking the $z$-transform ($z^{-1}$ denoting a one-bar delay) gives the first-order transfer function:

$$H_{\mathrm{EMA}}(z) = \frac{\mathrm{Out}(z)}{\mathrm{In}(z)} = \frac{\alpha}{1 - (1 - \alpha) z^{-1}}$$

At the **Nyquist frequency** ($f = 0.5\text{ cycles/bar}$, a 2-bar period), $z = e^{j\pi} = -1$ and $z^{-1} = -1$, so the maximum high-frequency attenuation of an EMA is bounded by:

$$H_{\mathrm{EMA}}(-1) = \frac{\alpha}{2 - \alpha}$$

Using Ehlers' nominal period-to-$\alpha$ relationship $\alpha = \frac{2\pi}{4\pi + P}$, a critical period of $P = 12$ bars gives $\alpha \approx 0.25576 \approx 0.25$ and:

$$H_{\mathrm{EMA}}(-1) \approx \frac{0.25}{2 - 0.25} = \frac{1}{7} \approx 0.14286 \quad\Longrightarrow\quad 20\log_{10}(0.14286) \approx -16.90\text{ dB} \approx -17\text{ dB}$$

Passing $14.3\%$ of bar-to-bar Nyquist noise makes an EMA an inherently weak low-pass filter. Ehlers' **SuperSmoother** solves both limitations without adding perceptible passband lag:

1. **Second-Order Butterworth Denominator ($12\text{ dB/octave}$ Roll-Off):** Two complex-conjugate poles double the asymptotic attenuation slope above cutoff compared to a single-pole EMA ($6\text{ dB/octave}$).
2. **Exact Transmission Zero at Nyquist ($-\infty\text{ dB}$):** Averaging the current and prior inputs via $\frac{1 + z^{-1}}{2}$ in the numerator forces $H_{\mathrm{SS}}(-1) = 0$ identically, completely eliminating 2-bar sampling/aliasing noise.

### 1.4 DSP Effect of Intraday Gap Openings and `$Degap` Preprocessing

On intraday charts, overnight session boundaries introduce price gaps. From a DSP perspective, an opening gap is a **step function** $\Delta p \cdot u(t - t_{\mathrm{open}})$ superimposed on continuous price discovery:

- **Jack** detects a large $2\sigma$ step in slope, shrinks $P_{\mathrm{Jack}} \to 2$ bars, and settles onto the new price level almost immediately.
- **Jill** detects the step in her own output, expands $P_{\mathrm{Jill}} \to 4 P_0$, and therefore exhibits a long exponential settling time toward the post-gap price level.
- Consequently, the oscillator $\mathrm{Osc}_t = \mathrm{Jack}_t - \mathrm{Jill}_t$ displays a large artificial **impulse response** at the session open followed by a slow exponential decay that reflects the overnight gap rather than intraday trend strength.

To prevent this artifact on intraday bars, Ehlers provides the `$Degap` preprocessor (Code Listing 4), which measures the session-opening jump relative to the prior degapped close and subtracts that running offset from intraday prices.

---

## 2. Theoretical Background from Ehlers' Books

Agents implementing ports in downstream repositories do not have access to Ehlers' books or articles. This section reproduces the complete mathematical derivations behind the SuperSmoother and pole-placement constants.

### 2.1 Unified Filter Theory (*Cycle Analytics for Traders*, Chapter 1)

In sampled data systems with unit bar spacing ($T = 1$), $z^{-1}$ is the one-bar delay operator ($x_{t-1} \leftrightarrow z^{-1} X(z)$). A 4-bar Simple Moving Average (SMA) has the transfer function (Equation 1-1):

$$H(z) = \frac{1}{4} + \frac{1}{4} z^{-1} + \frac{1}{4} z^{-2} + \frac{1}{4} z^{-3} \tag{1-1}$$

More generally, a nonrecursive **Finite Impulse Response (FIR)** filter of polynomial degree $N$ ($M = N + 1$ taps) is written (Equation 1-2):

$$H(z) = b_0 + b_1 z^{-1} + b_2 z^{-2} + \cdots + b_N z^{-N} \tag{1-2}$$

Any symmetric FIR filter has constant group delay (lag) across all frequencies equal to half its degree:

$$\mathrm{Lag}_{\mathrm{FIR}} = \frac{N}{2} = \frac{M - 1}{2}\text{ bars}$$

and when $M$ is even ($N$ is odd), $(1 + z^{-1})$ is a factor of $H(z)$, creating a transmission zero at the Nyquist frequency ($z = -1$).

Introducing recursive feedback terms in the denominator produces an **Infinite Impulse Response (IIR)** filter with rational transfer function (Equation 1-3):

$$H(z) = \frac{Y(z)}{X(z)} = \frac{b_0 + b_1 z^{-1} + b_2 z^{-2} + \cdots + b_N z^{-N}}{a_0 + a_1 z^{-1} + a_2 z^{-2} + \cdots + a_N z^{-N}} \tag{1-3}$$

which corresponds in the time domain to the difference equation (Equation 1-4):

$$y_t = \frac{\sum_{i=0}^{N} b_i x_{t-i} - \sum_{i=1}^{N} a_i y_{t-i}}{a_0} \tag{1-4}$$

### 2.2 Analog-to-Digital Butterworth Pole Mapping (*Cybernetic Analysis for Stocks and Futures*, Chapter 13)

An $N$-pole analog **Butterworth low-pass filter** with radian cutoff frequency $\Omega_c = \frac{2\pi}{P}$ has the maximally flat squared magnitude response:

$$|H(j\Omega)|^2 = \frac{1}{1 + (\Omega / \Omega_c)^{2N}}$$

whose first $2N - 1$ derivatives vanish at $\Omega = 0$ and whose $-3\text{ dB}$ half-power point lies at $\Omega = \Omega_c$. For $N = 2$ poles, the stable left-half $s$-plane poles lie on the circle $|s| = \Omega_c$ at angles $\pm 135^\circ$ (damping ratio $\zeta = \cos 45^\circ = \frac{1}{\sqrt{2}}$):

$$s_{1,2} = \Omega_c \left(-\cos 45^\circ \pm j \sin 45^\circ\right) = \frac{2\pi}{P}\left(-\frac{1}{\sqrt{2}} \pm j\frac{1}{\sqrt{2}}\right) = -\frac{\sqrt{2}\pi}{P} \pm j\frac{\sqrt{2}\pi}{P}$$

Mapping these continuous-time poles into the $z$-plane via matched pole mapping $z_{1,2} = e^{s_{1,2} T}$ with $T = 1$ bar yields complex-conjugate poles with:

- **Pole radius:** $Q = |z_{1,2}| = \exp\!\left(-\frac{\sqrt{2}\pi}{P}\right)$
- **Pole angle (radians):** $\omega = \angle z_1 = \frac{\sqrt{2}\pi}{P}\text{ rad}$ (equivalently $\frac{\sqrt{2} \cdot 180^\circ}{P}$ in degrees)

Expanding the denominator polynomial $(1 - z_1 z^{-1})(1 - z_2 z^{-1})$ produces:

$$(1 - Q e^{j\omega} z^{-1})(1 - Q e^{-j\omega} z^{-1}) = 1 - \underbrace{2 Q \cos(\omega)}_{c_1} z^{-1} + \underbrace{Q^2}_{c_2} z^{-2}$$

Notice why the **exact same angular constant** $\omega(P) = \frac{\sqrt{2}\pi}{P}$ appears in both $\exp(-\omega)$ and $\cos(\omega)$: the real and imaginary parts of the 2-pole Butterworth $s$-plane roots have equal magnitude $\frac{\sqrt{2}\pi}{P}$. In EasyLanguage, Ehlers wrote `1.414` for $\sqrt{2}$ and `3.14159` for $\pi$; **this master implementation restores exact IEEE-754 binary64 $\sqrt{2}$ and $\pi$**.

In Chapter 13 of *Cybernetic Analysis for Stocks and Futures* (2004), Ehlers presented the full bilinear-style two-pole and three-pole digital Butterworth filters (Equations 13.10 and 13.11, written with printed EasyLanguage approximations):

- **Two-Pole Digital Butterworth Filter (Equation 13.10):**
  $$\begin{aligned}
  a &= \exp\!\left(-\frac{\sqrt{2}\pi}{P}\right), \qquad b = 2 a \cos\!\left(\frac{\sqrt{2}\pi}{P}\right) \\
  \mathrm{Butter}_t &= \frac{1 - b + a^2}{4}\left(\mathrm{Price}_t + 2\,\mathrm{Price}_{t-1} + \mathrm{Price}_{t-2}\right) + b\,\mathrm{Butter}_{t-1} - a^2\,\mathrm{Butter}_{t-2}
  \end{aligned} \tag{13.10}$$

- **Three-Pole Digital Butterworth Filter (Equation 13.11):**
  $$\begin{aligned}
  a &= \exp\!\left(-\frac{\pi}{P}\right), \qquad b = 2 a \cos_{\mathrm{deg}}\!\left(\frac{1.738 \cdot 180}{P}\right), \qquad c = a^2 \\
  \mathrm{Butter}_t &= \frac{(1 - b + c)(1 - c)}{8}\left(\mathrm{Price}_t + 3\,\mathrm{Price}_{t-1} + 3\,\mathrm{Price}_{t-2} + \mathrm{Price}_{t-3}\right) \\
  &\quad + (b + c)\,\mathrm{Butter}_{t-1} - (c + b c)\,\mathrm{Butter}_{t-2} + c^2\,\mathrm{Butter}_{t-3}
  \end{aligned} \tag{13.11}$$

### 2.3 Modified Butterworth and the SuperSmoother (*Cycle Analytics for Traders*, Chapter 3)

In Chapter 3 of *Cycle Analytics for Traders* (2013), Ehlers observed that the $[1\;\;2\;\;1]$ binomial numerator in Equation (13.10) contributes $1.0$ full bar of FIR lag, whereas an all-pole filter (Equations 3-1 and 3-2) removes numerator lag completely at the cost of losing the Nyquist transmission zero. By using a minimal two-tap $[1\;\;1]/2$ numerator ($0.5$ bars of FIR lag), Ehlers obtained the **Two-Pole SuperSmoother** (Equation 3-3):

$$\begin{aligned}
Q &= \exp\!\left(-\frac{\sqrt{2}\pi}{P}\right) \\
c_1 &= 2 Q \cos\!\left(\frac{\sqrt{2}\pi}{P}\right), \qquad c_2 = Q^2, \qquad a_0 = \frac{1 - c_1 + c_2}{2} \\
\mathrm{SS}_t &= a_0\left(\mathrm{Price}_t + \mathrm{Price}_{t-1}\right) + c_1\,\mathrm{SS}_{t-1} - c_2\,\mathrm{SS}_{t-2}
\end{aligned} \tag{3-3}$$

Its $z$-domain transfer function is:

$$H_{\mathrm{SS}}(z) = \frac{a_0 (1 + z^{-1})}{1 - c_1 z^{-1} + c_2 z^{-2}}$$

Check of exact DC unity gain ($z = 1 \implies z^{-1} = 1$) and exact Nyquist null ($z = -1 \implies z^{-1} = -1$):

$$H_{\mathrm{SS}}(1) = \frac{2 a_0}{1 - c_1 + c_2} = \frac{1 - c_1 + c_2}{1 - c_1 + c_2} = 1, \qquad H_{\mathrm{SS}}(-1) = \frac{a_0 (1 - 1)}{1 + c_1 + c_2} = 0$$

Because sampling/aliasing noise rises at $6\text{ dB/octave}$ toward Nyquist while $H_{\mathrm{SS}}(z)$ rolls off at $12\text{ dB/octave}$ and vanishes identically at $z = -1$, the SuperSmoother suppresses both aliasing noise and systemic market noise with minimal phase lag.

---

## 3. Complete Indicator Equations and Numerical Contract

### 3.1 Original EasyLanguage Source Listings (MESA Paper & TASC Dec 2026)

For historical reference, the verbatim EasyLanguage listings from Ehlers' December 2026 article and MESA paper (plus the TradeStation Oscillator companion indicator) are reproduced below:

#### Code Listing 1: Jack & Jill Indicator
```easylanguage
{
Jack & Jill Indicator
(C) 2025 John F. Ehlers
}
Inputs:
Period0(20);

Vars:
Jack(0), Jill(0),
JackPeriod(20), JillPeriod(20),
JackRMS(0), JillRMS(0),
JackROC(0), JillROC(0);

//adaptive SuperSmoother
Jack = $SuperSmoother(Close, JackPeriod);

//RMS for Jack ROC
JackRMS = $RMS(Jack - Jack[1], 81);

//Normalize Jack ROC in Standard Deviations
If JackRMS <> 0 Then JackROC = AbsValue((Jack - Jack[1]) / JackRMS);
If JackROC > 2 Then JackROC = 2;

//Period for adaptive SuperSmoother (Jack) on next bar
JackPeriod = Period0*(1 - .5*JackROC)*(1 - .5*JackROC);
If JackPeriod < 2 Then JackPeriod = 2;

//contra-adaptive SuperSmoother
Jill = $SuperSmoother(Close, JillPeriod);

//RMS for Jill ROC
JillRMS = $RMS((Jill - Jill[1]), 81);

//Normalize Jill ROC in Standard Deviations
If JillRMS <> 0 Then JillROC = AbsValue((Jill - Jill[1]) / JillRMS);
If JillROC > 2 Then JillROC = 2;

//Period for contra-adaptive SuperSmoother (Jill) on next bar
JillPeriod = Period0*(1 + .5*JillROC)*(1 + .5*JillROC);

//Plot results
Plot1(Jack);
Plot2(Jill);
```

*(In TradeStation's companion `The Jack & Jill Oscillator` indicator, the exact same calculation ends with `Plot1(0, "Zero"); Plot2(Jack - Jill, "Jack & Jill Osc");`.)*

#### Code Listing 2: `$SuperSmoother` Function
```easylanguage
{
$SuperSmoother Function
(C) 2025 John F. Ehlers
}
Inputs:
Price(numericseries),
Period(numericsimple);

Vars:
a0(0),
Q(0),
c1(0),
c2(0);

Q = expvalue(-1.414*3.14159 / Period);
c1 = 2*Q*Cosine(1.414*180 / Period);
c2 = Q*Q;
a0 = (1 - c1 + c2) / 2;

If CurrentBar >= 4 Then
    $SuperSmoother = a0*(Price + Price[1]) + c1*$SuperSmoother[1] - c2*$SuperSmoother[2];
If Currentbar < 4 Then $SuperSmoother = Price;
```

#### Code Listing 3: `$RMS` Function
```easylanguage
{
$RMS Function
(C) 2025 John F. Ehlers
}
Inputs:
Price(numericseries),
Length(numericsimple);

Vars:
SumSq(0),
count(0);

SumSq = 0;
for count = 0 to Length - 1 Begin
    SumSq = SumSq + Price[count]*Price[count];
End;
If SumSq <> 0 Then $RMS = SquareRoot(SumSq / Length);
```

#### Code Listing 4: `$Degap` Function (Optional Intraday Preprocessor)
```easylanguage
{
$Degap Function
(C) 2025 John F. Ehlers
}
Inputs:
Price(numericseries),
SessionOpen(numericsimple),
TimeBars(numericsimple);

Vars:
Gap(0);

If Time = SessionOpen + TimeBars Then Gap = Price - $Degap[1];
$Degap = Price - Gap;
```

---

### 3.2 Authoritative Full-Precision Master Equations & IEEE-754 Evaluation Order

**Precision Contract:** Per specification, all mathematical constants in this master reference use full IEEE-754 binary64 precision:

$$\sqrt{2} = \texttt{math.sqrt(2.0)} = 1.4142135623730951, \qquad \pi = \texttt{math.pi} = 3.141592653589793$$

replacing EasyLanguage's truncated `1.414` and `3.14159`. Intentional design parameters (`0.5` period feedback weight, `2.0` standard-deviation ceiling, `2.0` Nyquist period floor, default `period0 = 20`, default `rms_length = 81`) are exact model constants, not truncated mathematical constants, and retain their exact values. Because full-precision $\sqrt{2}$ and $\pi$ replace `1.414` and `3.14159`, outputs differ in the 4th–5th significant digit from code using rounded constants while preserving Ehlers' exact recurrences and left-to-right operation order.

Let $p_t = \mathrm{Close}_t$ denote the input close price at 0-based bar index $t = 0, 1, 2, \dots$ (corresponding to 1-based EasyLanguage `CurrentBar` $k = t + 1$). Let $P_0 = \text{float}(\texttt{period0}) \ge 2.0$ and $R = \texttt{rms\_length} \ge 1$. Initialize:

$$P_{\mathrm{Jack}}^{\mathrm{curr}} = P_0, \qquad P_{\mathrm{Jill}}^{\mathrm{curr}} = P_0, \qquad \mathrm{RMS}_{\mathrm{Jack}}^{\mathrm{prev}} = 0.0, \qquad \mathrm{RMS}_{\mathrm{Jill}}^{\mathrm{prev}} = 0.0, \qquad \mathrm{ROC}_{\mathrm{Jack}} = 0.0, \qquad \mathrm{ROC}_{\mathrm{Jill}} = 0.0$$

#### Step 1: Full-Precision SuperSmoother Coefficients for Period $P \ge 2.0$

$$\omega(P) = \frac{\sqrt{2} \cdot \pi}{P}$$

$$Q(P) = \exp\!\left(-\omega(P)\right)$$

$$c_1(P) = \begin{cases} 0.0, & Q(P) = 0.0 \text{ (underflow guard)} \\ 2.0 \cdot Q(P) \cdot \cos\!\left(\omega(P)\right), & Q(P) \neq 0.0 \end{cases}$$

$$c_2(P) = Q(P) \cdot Q(P), \qquad a_0(P) = \frac{\left(1.0 - c_1(P)\right) + c_2(P)}{2.0}$$

*(Notice that in degrees, $\frac{\sqrt{2} \cdot 180^\circ}{P} \cdot \frac{\pi}{180^\circ} = \frac{\sqrt{2}\pi}{P} = \omega(P)$, so $\exp(-\omega)$ and $\cos(\omega)$ share the exact radian argument $\omega(P) = (\texttt{SQRT\_TWO} * \texttt{PI}) / P$.)*

#### Step 2: Update Independent Jack and Jill SuperSmoother Filters

EasyLanguage `CurrentBar < 4` corresponds to the first three bars ($t \in \{0, 1, 2\}$). On bar $t$, filter $p_t$ using the critical periods computed at the **end of bar $t - 1$** ($P_{\mathrm{Jack},t-1}$ and $P_{\mathrm{Jill},t-1}$, with $P_{-1} = P_0$):

$$\mathrm{Jack}_t = \begin{cases}
p_t, & t \in \{0, 1, 2\} \\
\left(a_0(P_{\mathrm{Jack},t-1}) \cdot (p_t + p_{t-1}) + c_1(P_{\mathrm{Jack},t-1}) \cdot \mathrm{Jack}_{t-1}\right) - c_2(P_{\mathrm{Jack},t-1}) \cdot \mathrm{Jack}_{t-2}, & t \ge 3
\end{cases}$$

$$\mathrm{Jill}_t = \begin{cases}
p_t, & t \in \{0, 1, 2\} \\
\left(a_0(P_{\mathrm{Jill},t-1}) \cdot (p_t + p_{t-1}) + c_1(P_{\mathrm{Jill},t-1}) \cdot \mathrm{Jill}_{t-1}\right) - c_2(P_{\mathrm{Jill},t-1}) \cdot \mathrm{Jill}_{t-2}, & t \ge 3
\end{cases}$$

#### Step 3: One-Bar Filter Differences (`t >= 1`) and Full-Window RMS Warmup Gate (`t < R`)

- At $t = 0$, no prior filtered value exists. Store $\mathrm{Jack}_0$ and $\mathrm{Jill}_0$ and return $(\mathrm{NaN}, \mathrm{NaN}, \mathrm{NaN})$. (Do **not** form EasyLanguage's zero-prehistory difference $p_0 - 0 = p_0$, which injects a spurious $p_0^2$ spike into the first $R$ bars of `SumSq`.)
- For every bar $t \ge 1$, compute the one-bar filter changes:
  $$\Delta\mathrm{Jack}_t = \mathrm{Jack}_t - \mathrm{Jack}_{t-1}, \qquad \Delta\mathrm{Jill}_t = \mathrm{Jill}_t - \mathrm{Jill}_{t-1}$$
  and push $\Delta\mathrm{Jack}_t$ and $\Delta\mathrm{Jill}_t$ into bounded circular buffers of capacity $R$.
- While fewer than $R$ differences have been collected ($1 \le t < R$):
  - Hold $P_{\mathrm{Jack},t} = P_0$ and $P_{\mathrm{Jill},t} = P_0$.
  - Return $(\mathrm{NaN}, \mathrm{NaN}, \mathrm{NaN})$.

#### Step 4: Rolling $R$-Bar Root Mean Square (`t >= R`)

Once $t \ge R$, accumulate the sum of squares in newest-to-oldest order (`count = 0` to `R - 1`), matching Code Listing 3:

$$\mathrm{SumSq}_{\mathrm{Jack},t} = \sum_{\mathrm{count}=0}^{R - 1} \left(\Delta\mathrm{Jack}_{t - \mathrm{count}}\right)^2, \qquad \mathrm{SumSq}_{\mathrm{Jill},t} = \sum_{\mathrm{count}=0}^{R - 1} \left(\Delta\mathrm{Jill}_{t - \mathrm{count}}\right)^2$$

Matching EasyLanguage Code Listing 3 (`If SumSq <> 0 Then $RMS = SquareRoot(SumSq / Length)`), each `$RMS` instance retains its previous value when `SumSq == 0.0` (initially `0.0`):

$$\mathrm{RMS}_{\mathrm{Jack},t} = \begin{cases} \sqrt{\mathrm{SumSq}_{\mathrm{Jack},t} / R}, & \mathrm{SumSq}_{\mathrm{Jack},t} \neq 0.0 \\ \mathrm{RMS}_{\mathrm{Jack},t-1}, & \mathrm{SumSq}_{\mathrm{Jack},t} = 0.0 \end{cases}$$

$$\mathrm{RMS}_{\mathrm{Jill},t} = \begin{cases} \sqrt{\mathrm{SumSq}_{\mathrm{Jill},t} / R}, & \mathrm{SumSq}_{\mathrm{Jill},t} \neq 0.0 \\ \mathrm{RMS}_{\mathrm{Jill},t-1}, & \mathrm{SumSq}_{\mathrm{Jill},t} = 0.0 \end{cases}$$

*(Why retaining `$RMS` matters mathematically: before any price move occurs, $\mathrm{RMS} = 0$ and $\mathrm{ROC} = 0$. Once any move has occurred, $\mathrm{RMS} > 0$ permanently; if prices later become completely flat for $R$ consecutive bars so $\mathrm{SumSq}_t = 0$ and $\Delta_t = 0$, retaining $\mathrm{RMS}_{t-1} > 0$ evaluates $\mathrm{ROC}_t = |0.0 / \mathrm{RMS}_{t-1}| = 0.0$, cleanly relaxing both periods back to $P_0$ rather than freezing $\mathrm{ROC}$ at a stale pre-flat value.)*

#### Step 5: Standard-Deviation Normalization and $2\sigma$ Clamping

$$\mathrm{ROC}^{\mathrm{raw}}_{\mathrm{Jack},t} = \begin{cases} |\Delta\mathrm{Jack}_t / \mathrm{RMS}_{\mathrm{Jack},t}|, & \mathrm{RMS}_{\mathrm{Jack},t} \neq 0.0 \\ \mathrm{ROC}_{\mathrm{Jack},t-1}, & \mathrm{RMS}_{\mathrm{Jack},t} = 0.0 \end{cases}, \qquad \mathrm{ROC}_{\mathrm{Jack},t} = \min\!\left(\mathrm{ROC}^{\mathrm{raw}}_{\mathrm{Jack},t},\; 2.0\right)$$

$$\mathrm{ROC}^{\mathrm{raw}}_{\mathrm{Jill},t} = \begin{cases} |\Delta\mathrm{Jill}_t / \mathrm{RMS}_{\mathrm{Jill},t}|, & \mathrm{RMS}_{\mathrm{Jill},t} \neq 0.0 \\ \mathrm{ROC}_{\mathrm{Jill},t-1}, & \mathrm{RMS}_{\mathrm{Jill},t} = 0.0 \end{cases}, \qquad \mathrm{ROC}_{\mathrm{Jill},t} = \min\!\left(\mathrm{ROC}^{\mathrm{raw}}_{\mathrm{Jill},t},\; 2.0\right)$$

#### Step 6: Quadratic Period Updates for Bar $t + 1$ and Oscillator Output

Preserving EasyLanguage's left-to-right multiplication `(Period0 * factor) * factor`:

$$f_{\mathrm{Jack},t} = 1.0 - 0.5 \cdot \mathrm{ROC}_{\mathrm{Jack},t}, \qquad P_{\mathrm{Jack},t} = \max\!\left(\left(P_0 \cdot f_{\mathrm{Jack},t}\right) \cdot f_{\mathrm{Jack},t},\; 2.0\right)$$

$$f_{\mathrm{Jill},t} = 1.0 + 0.5 \cdot \mathrm{ROC}_{\mathrm{Jill},t}, \qquad P_{\mathrm{Jill},t} = \left(P_0 \cdot f_{\mathrm{Jill},t}\right) \cdot f_{\mathrm{Jill},t}$$

Compute the oscillator and emit the three-field result:

$$\mathrm{Osc}_t = \mathrm{Jack}_t - \mathrm{Jill}_t, \qquad \mathrm{Result}_t = \left(\mathrm{Jack}_t,\; \mathrm{Jill}_t,\; \mathrm{Osc}_t\right)$$

#### Optional Intraday `$Degap` Equation (Code Listing 4)

For intraday bar stream $(p_t, \tau_t)$ where $\tau_t$ is the bar timestamp in `HHMM` integer format (e.g., `930` for 09:30), given `session_open` and `time_bars`, with initial `gap = 0.0` and `prev_degap = 0.0`:

$$\mathrm{Gap}_t = \begin{cases} p_t - \mathrm{Degap}_{t-1}, & \tau_t = \mathrm{SessionOpen} + \mathrm{TimeBars} \\ \mathrm{Gap}_{t-1}, & \text{otherwise} \end{cases}, \qquad \mathrm{Degap}_t = p_t - \mathrm{Gap}_t$$

---

### 3.3 Startup Timeline and Mathematical Invariants

| 0-Based Bar Index $t$ | Closes Seen | Diffs Collected | Internal Filter & Period State | Public Output `(jack, jill, osc)` |
|---|---|---|---|---|
| $t = 0$ (`CurrentBar = 1`) | $1$ | $0$ | $\mathrm{Jack}_0 = p_0$, $\mathrm{Jill}_0 = p_0$; $P_{\mathrm{Jack}} = P_{\mathrm{Jill}} = P_0$ | `(NaN, NaN, NaN)` |
| $t = 1, 2$ (`CurrentBar = 2, 3`) | $2, 3$ | $1, 2$ | $\mathrm{Jack}_t = p_t$, $\mathrm{Jill}_t = p_t$; $\Delta_t = p_t - p_{t-1}$; if $t < R$, periods remain $P_0$; if $t \ge R$ ($R \in \{1, 2\}$), periods tune on bar $t$ for bar $t + 1$ | `(NaN, NaN, NaN)` if $t < R$, else `(p_t, p_t, 0.0)` |
| $3 \le t < R$ (`CurrentBar >= 4`) | $t + 1$ | $t$ | Both filters recurse with $P_0$; $\Delta_t = y_t - y_{t-1}$ pushed to ring; periods held at $P_0$ | `(NaN, NaN, NaN)` |
| $t = R$ (First Primed Bar, $R \ge 3$) | $R + 1$ | $R$ | $\mathrm{Jack}_R$ and $\mathrm{Jill}_R$ both used $P_0$ on bars $0 \dots R$, so $\mathrm{Jack}_R == \mathrm{Jill}_R$ and $\mathrm{Osc}_R == 0.0$; first tuned $P_{\mathrm{Jack},R}$ and $P_{\mathrm{Jill},R}$ computed for bar $R + 1$ | $(\mathrm{Jack}_R,\; \mathrm{Jill}_R,\; 0.0)$ |
| $t \ge R + 1$ | $t + 1$ | $R$ (rolling) | $\mathrm{Jack}_t$ uses $P_{\mathrm{Jack},t-1} \in [2, P_0]$; $\mathrm{Jill}_t$ uses $P_{\mathrm{Jill},t-1} \in [P_0, 4 P_0]$; lines diverge whenever prior slope was nonzero | $(\mathrm{Jack}_t,\; \mathrm{Jill}_t,\; \mathrm{Jack}_t - \mathrm{Jill}_t)$ |

**Key Verification Invariants for Language Ports:**
1. **First Primed Bar Identity ($t = R$):** Because both filters use $P_0$ on every bar $0 \dots R$ (and for $R \in \{1, 2\}$, bars $1, 2$ are still in the $t < 3$ passthrough region where $\mathrm{Jack}_t = \mathrm{Jill}_t = p_t$), on bar $t = R$ we always have $\mathrm{Jack}_R == \mathrm{Jill}_R$ and $\mathrm{Osc}_R == 0.0$ identically for **every** $R \ge 1$.
2. **Unit RMS Identity ($R = 1$):** When $R = 1$, $\mathrm{RMS}_t = \sqrt{\Delta_t^2 / 1} = |\Delta_t|$. Whenever $\Delta_t \neq 0$, $\mathrm{ROC}_t = |\Delta_t| / |\Delta_t| = 1.0$ exactly, forcing $P_{\mathrm{Jack},t} = \max(2.0,\; 0.25 P_0)$ and $P_{\mathrm{Jill},t} = 2.25 P_0$.
3. **Nyquist Floor Identity ($P_0 = 2.0$):** Since $\mathrm{ROC}_{\mathrm{Jack},t} \in [0, 2]$, $(1 - 0.5\,\mathrm{ROC}_{\mathrm{Jack},t})^2 \in [0, 1]$, so $P_0 (1 - 0.5\,\mathrm{ROC}_{\mathrm{Jack},t})^2 \le 2.0$. The Nyquist floor clamps $P_{\mathrm{Jack},t} == 2.0$ on every bar, whereas $P_{\mathrm{Jill},t}$ varies contra-adaptively across $[2.0, 8.0]$.
4. **Period Bounds Invariant:** For all $P_0 \ge 2.0$ and all bars $t$:
   $$2.0 \le P_{\mathrm{Jack},t} \le P_0 \le P_{\mathrm{Jill},t} \le 4.0 \cdot P_0$$

---

## 4. Configuration Parameters and Output Specification

### 4.1 `JackAndJill` Parameters

| Parameter | Shortcut | Type | Valid Range | Default | Description |
|---|---|---|---|---:|---|
| `period0` | `P` | `int \| float` (excluding `bool`) | Finite $\ge 2.0$ (typical $4 \dots 120$) | `20` | Base (unadapted) SuperSmoother critical period $P_0$ in bars when slope is zero ($\mathrm{ROC} = 0$). |
| `rms_length` | `R` | `int` (excluding `bool`) | Integer $\ge 1$ (typical $10 \dots 120$, article default $81$) | `81` | Rolling window length $R$ for Root Mean Square ($\mathrm{RMS}$) normalization of one-bar Jack and Jill differences. Equals `warmup_bars`. |

**Design Notes on Defaults:**
- `period0 = 20` is Ehlers' default in the December 2026 article (representing approximately one trading month on daily bars; the Python Traders' Tip also illustrates `period0 = 120` for multi-month equity trends). The lower limit `2.0` is the discrete Nyquist period ($2$ samples per cycle), matching Pine Script (`minval = 2.0`), NinjaTrader (`[Range(2, int.MaxValue)]`), and Python Traders' Tip (`period0 >= 2`).
- `rms_length = 81` corresponds to 3 full U.S. equity regular-session days on 15-minute bars ($27 \times 3 = 81$) or roughly 4 months of daily bars. Exposing `rms_length` matches the TradingView Pine Script v6 Traders' Tip (`rmsLengthInput = 81, minval = 1`) and the sibling `adaptive-super-smoother` master.

### 4.2 `JackAndJillResult` Output Fields

| Field | Array Suffix | Type | Range | Description |
|---|---|---|---|---|
| `jack` | `JACK` | `float` | Price scale (`NaN` for $t < R$) | Closed-loop **Adaptive SuperSmoother** (`Plot1(Jack)`), fast price-tracking line. |
| `jill` | `JILL` | `float` | Price scale (`NaN` for $t < R$) | Closed-loop **Contra-Adaptive SuperSmoother** (`Plot2(Jill)`), cycle-free trend baseline. |
| `osc` | `OSC` | `float` | Signed price difference (`NaN` for $t < R$) | **Jack & Jill Oscillator** ($\mathrm{Jack}_t - \mathrm{Jill}_t$); sign gives trend direction, magnitude gives trend strength. |

---

## 5. Algorithmic Calculation Flow

```mermaid
flowchart TD
    A["Input bar t: close (validate finite int/float, not bool)"] --> B{"bars_seen < 3?<br/>(CurrentBar < 4)"}
    B -- Yes --> C["Passthrough seed:<br/>jack = close<br/>jill = close"]
    B -- No --> D["Compute SuperSmoother coeffs with full-precision sqrt(2) & pi:<br/>Jack uses prev jack_period; Jill uses prev jill_period<br/>jack = a0_j*(close + prev_close) + c1_j*jack_1 - c2_j*jack_2<br/>jill = a0_l*(close + prev_close) + c1_l*jill_1 - c2_l*jill_2"]
    C --> E["Shift SuperSmoother input & 2-bar output histories"]
    D --> E
    E --> F{"First bar (t == 0)?"}
    F -- Yes --> G["Record prev_jack = jack, prev_jill = jill<br/>Return (NaN, NaN, NaN)"]
    F -- No --> H["Compute 1-bar changes:<br/>jack_diff = jack - prev_jack<br/>jill_diff = jill - prev_jill<br/>Insert both into rms_length ring buffers;<br/>update prev_jack, prev_jill"]
    H --> I{"diff_count < rms_length?<br/>(t < rms_length)"}
    I -- Yes --> J["Hold jack_period = period0, jill_period = period0<br/>Return (NaN, NaN, NaN)"]
    I -- No --> K["Accumulate sum_sq_jack & sum_sq_jill newest-to-oldest (0 .. rms_length - 1)<br/>If sum_sq != 0: rms = sqrt(sum_sq / rms_length) else retain prev rms"]
    K --> L["Normalize & clamp in standard deviations:<br/>If rms != 0: roc = min(abs(diff / rms), 2.0) else retain prev roc"]
    L --> M["Update periods for bar t + 1 (left-to-right):<br/>jf = 1.0 - 0.5 * jack_roc; jack_period = max(2.0, (period0 * jf) * jf)<br/>lf = 1.0 + 0.5 * jill_roc; jill_period = (period0 * lf) * lf"]
    M --> N["Compute osc = jack - jill<br/>Return JackAndJillResult(jack, jill, osc)"]
```

---

## 6. Comparison Across December 2026 Traders' Tips Implementations

| Implementation | SuperSmoother Constants & Seed | RMS & Warmup Handling | Parameters & Outputs | Notes Relative to This Master |
|---|---|---|---|---|
| **Ehlers EasyLanguage** (MESA & TradeStation) | `1.414`, `3.14159`, `Cosine(1.414*180/Period)`; 3-bar seed (`CurrentBar < 4`). | `$RMS` divides by `81` from bar 1; bar-1 `Jack - Jack[1]` uses `Jack[1] = 0` (`Close[0] - 0` spike); `Vars: JackPeriod(20)` hardcoded. | `Period0(20)`; `Jack`, `Jill`, and companion `Jack - Jill` Oscillator. | Master upgrades `1.414`/`3.14159` to `sqrt(2)`/`pi`, seeds periods at `Period0`, and waits for `rms_length` valid diffs before adapting/emitting. |
| **TradingView Pine Script v6** (PineCoders) | `1.414 * math.pi / period` in both `exp` and `cos`; `bar_index >= 4` (4 seed bars instead of 3); `var float jackPeriod = 20.0` hardcoded! | `ta.change` is `na` on bar 0; `ta.sma(d*d, rmsLengthInput)` is `na` until `t == rmsLengthInput`, `nz(...)` holds `ROC = 0` during warmup! | `periodInput = 20.0` (`minval = 2.0`), `rmsLengthInput = 81` (`minval = 1`); plots `Jack`, `Jill`, `Oscillator`. | Confirms `(period0, rms_length)` parameterization and holding periods unadapted until `t == rms_length` (when `periodInput == 20`). |
| **RealTest** | Built-in `EhlersSS(Close, period)` re-evaluated stateful per bar. | `nonan(..., 0)` holds `rocSD = 0` (so `Period = Period0`) throughout the 81-bar `SumSQ(Ref1 - Ref2, 81)` warmup (`t < 81`)! | `Period0 = 20`; `Jack`, `Jill`, `JJosc = Jack - Jill`. | Matches our exact warmup state machine (`Period = Period0` for `t < 81`, first tuning at `t = 81`). |
| **NinjaTrader 8 C#** (Jesse Nelson) | `1.414 * Math.PI` in both `Exp` and `Cos`; 3-bar seed (`CurrentBar < 3`); `CurrentBar == 0 ? Period0 : period[1]`. | Avoids bar-0 zero-prehistory jump, but uses expanding `lookback = Math.Min(CurrentBar, 81)` and adapts from `t = 1`. | `Period0 = 20` (`[Range(2, int.MaxValue)]`); `Jack`, `Jill`, `JackAndJillOscillator`. | Confirms `Period0` initial period fix (`CurrentBar == 0 ? Period0 : ...`) and 3-bar seed (`t < 3`). |
| **Python Traders' Tip** (Rajeev Jain) | `1.414 * 3.14159` in `exp` and `1.414 * np.pi` in `cos`; 3-bar seed (`i < 3`); `jack_period = jill_period = 20.0` hardcoded even when `period0 = 120`! | Reproduces EasyLanguage `jack[0] - 0.0` spike, divides rolling sum by fixed `81` from bar 0, and retains last nonzero RMS on `SumSq == 0`. | `period0 = 20` (`>= 2`, example uses `period0 = 120`); DataFrame `Jack`, `Jill`, `Oscillator`. | Confirms `period0 >= 2` validation, `period0 = 120` test benchmark, and retained-RMS semantics when `SumSq == 0`. |
| **Wealth-Lab 9 C#** (Dion Kurczek) | Library `Jack`, `Jill`, `JackJillOsc` indicators. | Uses `FirstValidIndex` warmup gating before strategy evaluation. | `Period0 = 20`; `Jack`, `Jill`, `JackJillOsc`. | Confirms 3-series decomposition (`Jack`, `Jill`, `Osc`) and Ehlers' uphill/downhill trend rules. |
| **The Zorro Project C** (Petra Volkova) | `Smooth(Data, Period[0])` with sign factor `F = +1` (Jack) and `F = -1` (Jill); `series(Period0, -1)`. | `sqrt(SumSq(series(Val), 81) / 81)` with `LookBack = 200`. | `Period0 = 20`; `Jack`, `Jill`, `Osc = Jack - Jill`. | Confirms unified sign-symmetric formulation `(1 -/+ 0.5 * ROC)^2` with initial `Period0`. |

---

## 7. Confirmed Parameter Grid and Multi-Language Test Data

### 7.1 Confirmed 20-Combination Grid (20 Cases × 3 Outputs = 60 Arrays per Language)

All five fixture files (`test_testdata.py`, `testdata_test.go`, `testdata.ts`, `testdata.rs`, `testdata.zig`) preserve the 252-bar `INPUT_CLOSE` (`testInput` / `test_input`) input series and append 60 expected output arrays from the 20 user-confirmed `(period0, rms_length)` combinations:

| # | `period0` (`P`) | `rms_length` (`R`) | Tag | Warmup `NaN`s | Primed Bars | What it tests |
|---:|---:|---:|---|---:|---:|---|
| 1 | `20` | `81` | `P20_R81` | 81 | 171 | TASC article and MESA code defaults |
| 2 | `2` | `81` | `P2_R81` | 81 | 171 | Nyquist floor (`JackPeriod` clamped at `2.0`; `JillPeriod` expands in `[2, 8]`) |
| 3 | `4` | `81` | `P4_R81` | 81 | 171 | Ultra-short base period with frequent `JackPeriod = 2` floor clamping |
| 4 | `7.5` | `15` | `P7_5_R15` | 15 | 237 | Fractional short base period with fast 15-bar RMS window |
| 5 | `10` | `81` | `P10_R81` | 81 | 171 | Ehlers' standard 10-bar aliasing-noise period |
| 6 | `12` | `81` | `P12_R81` | 81 | 171 | Ehlers' 12-bar SuperSmoother critical period benchmark |
| 7 | `12.5` | `81` | `P12_5_R81` | 81 | 171 | Non-integer base period exercising `_` decimal formatting |
| 8 | `14` | `20` | `P14_R20` | 20 | 232 | Short-medium period with 20-bar RMS window |
| 9 | `30` | `81` | `P30_R81` | 81 | 171 | Medium-long base period |
| 10 | `40` | `81` | `P40_R81` | 81 | 171 | Long swing-trend base period with frequent `JillROC = 2` capping |
| 11 | `60` | `81` | `P60_R81` | 81 | 171 | Quarterly daily trend base period |
| 12 | `120` | `81` | `P120_R81` | 81 | 171 | Python Traders' Tip 120-bar base period |
| 13 | `20` | `1` | `P20_R1` | 1 | 251 | Unit RMS window (`ROC = 1` identity, primes inside 3-bar SuperSmoother seed) |
| 14 | `20` | `2` | `P20_R2` | 2 | 250 | Two-bar RMS window priming inside 3-bar SuperSmoother seed |
| 15 | `20` | `10` | `P20_R10` | 10 | 242 | Short 10-bar RMS window with frequent `2`-sigma capping |
| 16 | `20` | `20` | `P20_R20` | 20 | 232 | Equal base period and RMS window |
| 17 | `20` | `50` | `P20_R50` | 50 | 202 | Intermediate 50-bar RMS window |
| 18 | `20` | `120` | `P20_R120` | 120 | 132 | Long 120-bar RMS window |
| 19 | `20` | `251` | `P20_R251` | 251 | 1 | Single-bar primed boundary on 252 closes (`osc == 0.0` at `t = 251`) |
| 20 | `20` | `252` | `P20_R252` | 252 | 0 | Fully unprimed boundary on 252 closes (all `NaN`) |

### 7.2 Cross-Language Fixture Naming and Serialization Format

For each parameter tag `<TAG>` (e.g., `P20_R81`, `P12_5_R81`) and output suffix `<OUT>` $\in \{\text{`JACK`}, \text{`JILL`}, \text{`OSC`}\}$:

| Language | File | Package / Module | Declaration Signature | NaN Literal |
|---|---|---|---|---|
| **Python** | `test_testdata.py` | top-level module | `EXPECTED_<TAG>_<OUT> = [...]` | `NaN` (`NaN = math.nan`) |
| **Go** | `testdata_test.go` | `package jackandjill` | `var expected<TAG>_<OUT> = []float64{...}` | `math.NaN()` |
| **TypeScript** | `testdata.ts` | ES module | `export const expected<TAG>_<OUT>: number[] = [...];` | `NaN` |
| **Rust** | `testdata.rs` | `pub mod testdata` | `pub fn expected_<tag>_<out>() -> Vec<f64>` | `f64::NAN` |
| **Zig** | `testdata.zig` | top-level module | `pub fn expected<TAG>_<OUT>() [252]f64` | `nan` (`math.nan(f64)`) |

- **Two-Line Header Comments:** Every array in all 5 files is preceded by:
  1. `<comment> <What it tests>`
  2. `<comment> period0=<period0>, rms_length=<rms_length>; output=<jack|jill|osc>`
- **15-Digit Floating-Point Precision:** Internal state uses unrounded IEEE-754 binary64. Serialized values use 15 significant decimal digits (`format(value, ".15g")`, normalizing `-0.0` to `0.0` and appending `.0` when neither `.` nor `e`/`E` is present so integer-valued floats like `0.0` compile cleanly in Rust `Vec<f64>` and Zig `[252]f64`).

---

## 8. Porting Notes and Gotchas

1. **Use Full-Precision $\sqrt{2}$ and $\pi$ (`SQRT_TWO * PI / period`):**
   Do **not** copy EasyLanguage's truncated `1.414` or `3.14159`. Compute `omega = (sqrt(2.0) * pi) / period` in binary64 and pass `omega` to both `exp(-omega)` and `cos(omega)`.
2. **Initialize `jack_period` and `jill_period` to `float(period0)` (Not `20.0`):**
   EasyLanguage wrote `Vars: JackPeriod(20), JillPeriod(20)` only because EasyLanguage variable initializers require literals. Always initialize both tuned periods to `float(period0)` and hold them at `float(period0)` until `diff_count == rms_length`.
3. **Closed-Loop Causal Ordering:**
   On bar $t$, filter `jack` and `jill` **first** using `jack_period` and `jill_period` computed on bar $t - 1$. Only **after** computing `jack_diff`, `jill_diff`, and their rolling RMS values do you update `jack_period` and `jill_period` for bar $t + 1$.
4. **Interaction Between 3-Bar SuperSmoother Seed (`t < 3`) and Small `rms_length` (`R = 1, 2`):**
   When `rms_length` is `1` or `2` (Cases `P20_R1` and `P20_R2`), RMS priming occurs at `t = 1` or `t = 2`, while the SuperSmoother is still in its 3-bar passthrough region (`t < 3`, where `jack = jill = close`). Periods already tune on those primed bars (`t = 1, 2`), so at `t = 3` (the first recursive IIR bar) `jack` and `jill` immediately use the tuned periods from `t = 2`!
5. **Floor `jack_period` at `2.0`; Do Not Cap `jill_period`:**
   `jack_period` can drop to `0.0` when `jack_roc == 2.0`, so `max(2.0, ...)` is essential. `jill_period` expands into `[period0, 4.0 * period0]` and has no upper clamp (and since `period0 >= 2.0`, `jill_period >= 2.0` automatically).
6. **Nonnegative Circular-Buffer Indexing:**
   Traverse the `rms_length` ring buffer newest-to-oldest (`count = 0 .. capacity - 1`) via `(newest + capacity - count) % capacity`. Adding `capacity` before subtracting `count` avoids negative remainder bugs in C/Go/Rust and unsigned integer underflow panics in Rust/Zig.
7. **Plain IEEE-754 Loop Summation (No Compensated Summation):**
   Accumulate `sum_sq` with a plain newest-to-oldest `for` loop (`sum_sq = sum_sq + val * val`), matching Go, Rust, Zig, TypeScript, and EasyLanguage. Do not substitute compensated summation helpers (such as Python 3.12+ built-in `sum()` on floats), which alter rounding in the 15th-16th digit.

---

## 9. References and BibTeX

1. **John F. Ehlers**, “A Trend Indicator: The Jack & Jill Indicator,” *Technical Analysis of Stocks & Commodities*, Vol. 44, No. 12, December 2026.
2. **John F. Ehlers**, “The Jack & Jill Indicator,” MESA Software technical paper, 2025/2026, [http://www.mesasoftware.com/papers/The%20Jack%20and%20Jill%20Indicator.pdf](http://www.mesasoftware.com/papers/The%20Jack%20and%20Jill%20Indicator.pdf).
3. **Traders' Tips**, “Traders' Tips — December 2026: The Jack & Jill Indicator,” *Technical Analysis of Stocks & Commodities*, Vol. 44, No. 12, December 2026.
4. **John F. Ehlers**, “Improved Filter Performance: Adaptive SuperSmoother,” *Technical Analysis of Stocks & Commodities*, Vol. 44, No. 9, September 2026, [https://www.mesasoftware.com/papers/Adaptive%20SuperSmoother.pdf](https://www.mesasoftware.com/papers/Adaptive%20SuperSmoother.pdf).
5. **John F. Ehlers**, *Cybernetic Analysis for Stocks and Futures: Cutting-Edge DSP Technology to Improve Your Trading*, John Wiley & Sons, Hoboken, NJ, 2004, ISBN 978-0-471-46307-8, Chapter 13 (“Super Smoother Filter,” pp. 193–205).
6. **John F. Ehlers**, *Cycle Analytics for Traders: Advanced Technical Trading Concepts*, John Wiley & Sons, Hoboken, NJ, 2013, ISBN 978-1-118-72860-4, Chapter 1 (“Unified Filter Theory,” pp. 1–12) and Chapter 3 (“Smoothing Filters on Steroids,” pp. 23–35).
7. **John F. Ehlers**, *Cybernetic Trading Indicators*, Amazon, 2025.

```bibtex
@article{ehlers2026jack_jill_tasc,
  author  = {John F. Ehlers},
  title   = {A Trend Indicator: The Jack \& Jill Indicator},
  journal = {Technical Analysis of Stocks \& Commodities},
  volume  = {44},
  number  = {12},
  year    = {2026},
  month   = dec
}

@misc{ehlers_jack_jill_indicator,
  author       = {John F. Ehlers},
  title        = {The Jack and Jill Indicator},
  year         = {2026},
  howpublished = {MESA Software Technical Paper},
  url          = {http://www.mesasoftware.com/papers/The%20Jack%20and%20Jill%20Indicator.pdf}
}

@article{tasc2026_12_traders_tips,
  author  = {{Technical Analysis, Inc.}},
  title   = {Traders' Tips --- December 2026: The Jack \& Jill Indicator},
  journal = {Technical Analysis of Stocks \& Commodities},
  volume  = {44},
  number  = {12},
  year    = {2026},
  month   = dec
}

@article{ehlers2026adaptive_supersmoother_tasc,
  author  = {John F. Ehlers},
  title   = {Improved Filter Performance: Adaptive SuperSmoother},
  journal = {Technical Analysis of Stocks \& Commodities},
  volume  = {44},
  number  = {9},
  year    = {2026},
  month   = sep
}

@misc{ehlers_adaptive_super_smoother,
  author       = {John F. Ehlers},
  title        = {Adaptive SuperSmoother},
  year         = {2026},
  howpublished = {MESA Software Technical Paper},
  url          = {https://www.mesasoftware.com/papers/Adaptive%20SuperSmoother.pdf}
}

@book{ehlers2004cybernetic,
  author    = {John F. Ehlers},
  title     = {Cybernetic Analysis for Stocks and Futures: Cutting-Edge DSP Technology to Improve Your Trading},
  publisher = {John Wiley \& Sons},
  address   = {Hoboken, NJ},
  year      = {2004},
  isbn      = {978-0-471-46307-8},
  chapter   = {13}
}

@book{ehlers2013cycle,
  author    = {John F. Ehlers},
  title     = {Cycle Analytics for Traders: Advanced Technical Trading Concepts},
  publisher = {John Wiley \& Sons},
  address   = {Hoboken, NJ},
  year      = {2013},
  isbn      = {978-1-118-72860-4},
  chapter   = {1, 3}
}

@book{ehlers2025cybernetic_indicators,
  author    = {John F. Ehlers},
  title     = {Cybernetic Trading Indicators},
  publisher = {Amazon},
  year      = {2025}
}
```
