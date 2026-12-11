import { AmDetector } from './am-detector.js';
import * as data from './testdata.js';
import { Bar } from '../../../entities/bar.js';
import { Quote } from '../../../entities/quote.js';
import { Trade } from '../../../entities/trade.js';
import { Scalar } from '../../../entities/scalar.js';
import { IndicatorIdentifier } from '../../core/indicator-identifier.js';
import { Shape } from '../../core/outputs/shape/shape.js';
import { createIndicator } from '../../factory/factory.js';

function checkValue(actual: number, expected: number): void {
    if (Number.isNaN(expected)) expect(Number.isNaN(actual)).toBeTrue();
    else { expect(Number.isFinite(actual)).toBeTrue(); expect(actual).toBeCloseTo(expected, 13); }
}

describe('AmDetector', () => {
    const cases: [number, number, number[]][] = [
        [4,8,data.expectedE4_A8], [1,1,data.expectedE1_A1], [1,8,data.expectedE1_A8], [4,1,data.expectedE4_A1],
        [2,4,data.expectedE2_A4], [4,4,data.expectedE4_A4], [4,16,data.expectedE4_A16], [4,32,data.expectedE4_A32],
        [8,8,data.expectedE8_A8], [8,16,data.expectedE8_A16], [16,8,data.expectedE16_A8], [16,16,data.expectedE16_A16],
        [32,32,data.expectedE32_A32], [4,249,data.expectedE4_A249], [4,250,data.expectedE4_A250], [252,1,data.expectedE252_A1],
    ];
    for (const [envelopeLength, averageLength, expected] of cases) {
        it(`matches E${envelopeLength} A${averageLength} through direct, bar, and replay updates`, () => {
            const detector = new AmDetector({ envelopeLength, averageLength });
            expect(expected.length).toBe(252);
            for (let replay = 0; replay < 2; replay++) {
                data.testInput.forEach((close, i) => {
                    let actual: number;
                    if (replay === 0) actual = detector.update(close, data.testOpen[i]);
                    else {
                        const bar = new Bar();
                        bar.time = new Date(i * 1000); bar.open = data.testOpen[i]; bar.close = close;
                        bar.high = data.testHigh[i]; bar.low = data.testLow[i];
                        const output = detector.updateBar(bar);
                        expect(output.length).toBe(1);
                        expect((output[0] as Scalar).time).toEqual(bar.time);
                        actual = (output[0] as Scalar).value;
                    }
                    checkValue(actual, expected[i]);
                    expect(detector.isPrimed()).toBe(i >= envelopeLength + averageLength - 2);
                });
                detector.reset(); expect(detector.isPrimed()).toBeFalse(); expect(Number.isNaN(detector.value)).toBeTrue();
            }
            const alternate = new AmDetector({ envelopeLength, averageLength, inputMode: 'close_difference' });
            checkValue(alternate.update(data.testInput[0]), NaN);
            for (let i = 1; i < 252; i++) checkValue(alternate.update(data.testInput[i]), detector.update(data.testInput[i], data.testInput[i-1]));
            expect(alternate.warmupBars).toBe(detector.warmupBars + 1);
        });
    }
    it('preserves constant differences, spike support, and gap exclusion', () => {
        for (const difference of [0,2,-2]) {
            const detector = new AmDetector();
            for (let i=0;i<20;i++) {const actual=detector.update(100+difference,100);if(i>=10) expect(actual).toBe(Math.abs(difference));}
        }
        const detector = new AmDetector();
        const values=Array.from({length:45},(_,i)=>detector.update(i===20?8:0,0));
        expect(values.slice(20,32)).toEqual([1,2,3,4,4,4,4,4,3,2,1,0]);
        const paired=new AmDetector({envelopeLength:1,averageLength:1});
        const alternate=new AmDetector({envelopeLength:1,averageLength:1,inputMode:'close_difference'});
        paired.update(100,100);alternate.update(100);
        expect(paired.update(150,150)).toBe(0);expect(alternate.update(150)).toBe(50);
    });
    it('rejects invalid inputs and overflow without consuming observations', () => {
        for(const params of [{envelopeLength:0},{averageLength:0},{envelopeLength:1.5},{envelopeLength:true},{inputMode:'bad'}]) expect(()=>new AmDetector(params as any)).toThrow();
        const detector=new AmDetector(),control=new AmDetector();
        for(let i=0;i<20;i++){detector.update(data.testInput[i],data.testOpen[i]);control.update(data.testInput[i],data.testOpen[i]);}
        for(const [close,open] of [[NaN,1],[1,Infinity],[1,undefined],[1e308,-1e308]]) {
            const before=detector.value,count=detector.samplesSeen;
            expect(()=>detector.update(close as number,open)).toThrow();expect(detector.value).toBe(before);expect(detector.samplesSeen).toBe(count);
        }
        expect(detector.update(data.testInput[20],data.testOpen[20])).toBe(control.update(data.testInput[20],data.testOpen[20]));
        const overflow=new AmDetector({envelopeLength:1,averageLength:2});overflow.update(1e308,0);
        expect(()=>overflow.update(1e308,0)).toThrow();expect(overflow.samplesSeen).toBe(1);expect(overflow.update(0,0)).toBe(5e307);
    });
    it('registers defaults, metadata, modes, and entity timestamps', () => {
        const metadata=createIndicator(IndicatorIdentifier.AmDetector,{}).metadata();
        expect(metadata.identifier).toBe(IndicatorIdentifier.AmDetector);expect(metadata.mnemonic).toBe('amd(4,8)');
        expect(metadata.outputs.length).toBe(1);expect(metadata.outputs[0].shape).toBe(Shape.Scalar);expect(metadata.outputs[0].kind).toBe(0);
        expect(metadata.outputs[0].mnemonic).toBe(metadata.mnemonic);
        expect(new AmDetector({inputMode:'close_difference'}).metadata().mnemonic).toBe('amd(4,8,close_difference)');
        const time=new Date(0),scalar=new Scalar({time,value:10}),trade=new Trade({time,price:10,volume:1}),quote=new Quote({time,bidPrice:9,askPrice:11,bidSize:1,askSize:1});
        for(const [sample,method,want] of [[scalar,'updateScalar',0],[trade,'updateTrade',0],[quote,'updateQuote',2]] as const){
            const detector=new AmDetector({envelopeLength:1,averageLength:1});
            const result=(detector[method] as any).call(detector,sample)[0] as Scalar;
            expect(result.time).toEqual(time);expect(result.value).toBe(want);
        }
        for(const params of [{envelopeLength:0},{averageLength:1.5},{inputMode:'bad'}])expect(()=>createIndicator(IndicatorIdentifier.AmDetector,params)).toThrow();
    });
});
