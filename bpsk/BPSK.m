classdef BPSK
    %BPSK Summary of this class goes here
    %   Detailed explanation goes here
    
    properties
        pulseShape %can be vector or something like comm.RaisedCosineTransmitFilter (would need to be configured from the outside)
        matchedFilter %can be vector or something like comm.RaisedCosineReceiveFilter (would need to be configured from the outside)
        samplesPerSymbol_tx
        samplesPerSymbol_rx
        isPulseShapeVector
        isMatchedFilterVector
    end
    
    methods
        function obj = BPSK(pulseShape, matchedFilter, samplesPerSymbol_tx, samplesPerSymbol_rx)
            arguments
                pulseShape = ones(1e3);
                matchedFilter = ones(1e3);
                samplesPerSymbol_tx = 1e3;
                samplesPerSymbol_rx = 1e3;
            end
            %BPSK Construct an instance of this class
            %   Detailed explanation goes here
            if isnumeric(pulseShape)
                obj.pulseShape = pulseShape;
                obj.isPulseShapeVector = true;
            else
                obj.pulseShape = clone(pulseShape);
                obj.isPulseShapeVector = false;
            end
            if isnumeric(matchedFilter)
                obj.matchedFilter = matchedFilter;
                obj.isMatchedFilterVector = true;
            else
                obj.matchedFilter = clone(matchedFilter);
                obj.isMatchedFilterVector = false;
            end
            obj.samplesPerSymbol_tx = samplesPerSymbol_tx;
            obj.samplesPerSymbol_rx = samplesPerSymbol_rx;
        end
        
        function symbols = modulate(obj, bits)
            %modulate modulates with BPSK and given pulseform
            %   depending on the given filter (either vector or
            %   comm.<filter>-object), the function computes the correct
            %   samples for transmitting.
            if(obj.isPulseShapeVector)
                symbols = kron(bits, obj.pulseShape);
            else
                symbols = obj.pulseShape(bits);
            end
        end

        function bits = demodulate(obj, symbols)
            %demodulate demotulates incoming BPSK with pulsforms to bits
            %   depending on the given filter (either vector or
            %   comm.<filter>-object), the function computes the correct
            %   bits from received samples of symbols.
            if(obj.isMatchedFilterVector)
                temp = downsample(conv(obj.matchedFilter, symbols), obj.samplesPerSymbol_rx);
                bits = temp(2:end); % discards 1st value (always 0)
                bits = sign(bits);
            else
                bits = obj.matchedFilter(symbols);
                bits = sign(bits);
            end
        end
    end
end

