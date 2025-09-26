CREATE OR REPLACE PROCEDURE SpEnrichTxnExchRate_h_Custom(IPTXNTYPE           IN CONSOLIDATEDTXNTBL.TRANSACTIONTYPE%TYPE,
                                                    IPAPPDATE           IN SYSPARAMTBL.DATETODAY%TYPE,
                                                    IPKEYSTRING         IN OUT SPRESULTTBL.KEYSTRING%TYPE,
                                                    OPERRCODE           OUT SPRESULTTBL.ERRORCODE%TYPE,
                                                    OPERRMESSAGE        OUT SPRESULTTBL.DESCRIPTION%TYPE,
                                                    OPERRNUMBER         OUT SPRESULTTBL.ERRORNUMBER%TYPE,
                                                    IPMODE              IN VARCHAR2 := NULL,
                                                    IPTRANSACTIONNUMBER IN CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER%TYPE := NULL,
                                                    --HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Starts
                                                    IPFUNDID            IN CONSOLIDATEDTXNTBL.FUNDID%TYPE := NULL,
                                                    IPGONUMBER          IN GORECONDETAILSTBL_CUSTOM.GONUMBER%TYPE)
                                                    --HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Ends
												
AS 
 /***************************************************************************
    **
    **  This source is part of the Oracle FLEXCUBE Investor Services Software System
    **  AND is copyrighted by Oracle Financial Services Software Limited.
    **
    **  All rights reserved.  No part of this work may be reproduced,
    **  stored in a retrieval system, adopted or transmitted in any form or
    **  by any means, electronic, mechanical, photographic, graphic,
    **  optic recording or otherwise, translated in any language or
    **  computer language, without the prior written permission of
    **  Oracle Financial Services Software Limited.
    **
    **  Oracle Financial Services Software Limited.
    **  10-11, SDF I, SEEPZ, Andheri (East),
    **  Mumbai - 400 096.
    **  India
    **
    **  Copyright © 1995 - 2025 Oracle Financial Services Software Limited.
    **
    ****************************************************************************
    ** File Name            : SpEnrichTxnExchRate_h_Custom.prc
    ** Procedure Name       : SpEnrichTxnExchRate_h_Custom
    **
    ** Description          : 
    **
    ** Written by           : 
    ** Date of creation     : 

    ****************************************************************************/
	G_FUNDBASECURRENCY     		FUNDDEMOGRAPHICSTBL.FUNDBASECURRENCY%TYPE;
	--STRFROMCCY             	CURRENCYTBL.CURRENCYCODE%TYPE;
	--STRTOCCY               	CURRENCYTBL.CURRENCYCODE%TYPE;
	tRoundMethodForCcy          CURRENCYTBL.ROUNDOFFTRUNCATE%TYPE;
	tNoOfDecimalsForCcy         CURRENCYTBL.NOOFDECIMALS%TYPE;
	T_TRANSACTIONTYPE            CONSOLIDATEDTXNTBL.TRANSACTIONTYPE%TYPE;
	PKGERROR              	 SPRESULTTBL%ROWTYPE;
	L_INDX NUMBER;
	T_ALLOC_LAG 			NUMBER DEFAULT 0;
	TYPE TXN_RECTYPE IS RECORD(
	EXCHANGERATESTATUS   CONSOLIDATEDTXNTBL.EXCHANGERATESTATUS%TYPE,
	AMOUNTAPPLIED        CONSOLIDATEDTXNTBL.AMOUNTAPPLIED%TYPE,
	EXCHANGERATEAPPLIED  CONSOLIDATEDTXNTBL.EXCHANGERATEAPPLIED%TYPE,
	--EXCHANGERATESERIALNO CONSOLIDATEDTXNTBL.EXCHANGERATESERIALNO%TYPE,
	--EUROEQUIVALENT       CONSOLIDATEDTXNTBL.EUROEQUIVALENT%TYPE,
	TRANSACTIONNUMBER    CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER%TYPE);
	TYPE TXN_TABTYPE IS TABLE OF TXN_RECTYPE INDEX BY BINARY_INTEGER;
	TXN_TABTYPE_ARRAY TXN_TABTYPE;
    TYPE CURRENCY_TBL IS TABLE OF CURRENCYTBL%ROWTYPE INDEX BY BINARY_INTEGER;	
	PKGCURRCODE          CURRENCY_TBL;
	RECCount NUMBER := 0;
	Cursor AllCurrency
	is
	Select c.* from
	CurrencyTbl c;
--HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Starts
--CURSOR C_CONSTXNTBL(TRANSACTIONTYPE_IN CONSOLIDATEDTXNTBL.TRANSACTIONTYPE%TYPE, TRANSACTIONDATE_IN CONSOLIDATEDTXNTBL.TRANSACTIONDATE%TYPE, TRANSACTIONNUMBER_IN CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER%TYPE, FUNDID_IN CONSOLIDATEDTXNTBL.FUNDID%TYPE) IS
CURSOR C_CONSTXNTBL(TRANSACTIONTYPE_IN CONSOLIDATEDTXNTBL.TRANSACTIONTYPE%TYPE, TRANSACTIONDATE_IN CONSOLIDATEDTXNTBL.TRANSACTIONDATE%TYPE, TRANSACTIONNUMBER_IN CONSOLIDATEDTXNTBL.TRANSACTIONNUMBER%TYPE, FUNDID_IN CONSOLIDATEDTXNTBL.FUNDID%TYPE,GONUMBER_IN GORECONDETAILSTBL_CUSTOM.GONUMBER%TYPE) IS
--HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Ends
    SELECT C.TRANSACTIONTYPE,
           C.TRANSACTIONDATE,
           C.TRANSACTIONNUMBER,
           C.TRANSACTIONMODE,
           C.TRANSACTIONCURRENCY,
           C.TRANSACTIONCURRENCYAMOUNT,
           C.FUNDID,
           C.TOFUNDID,
           C.OVERRIDEEXCHANGERATE,
           C.EXCHANGERATESTATUS,
           C.AMOUNTAPPLIED,
           C.EXCHANGERATEAPPLIED,
           C.EXCHANGERATEOVERRIDEN,
           C.EXCHANGERATESERIALNO,
           C.EUROEQUIVALENT,
           C.SOURCEID,
           C.FXDEALDATE,
           C.FXVALUEDATE,
           C.MODULEID,
		   B.EXCHANGERATE,
		   CC.COMMONDEALINGDATE,
		   C.REFTYPE,
		   C.REFERENCENUMBER,
		    --HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Starts
		   F.FUNDBASECURRENCY,
		   B.GONUMBER
		   --HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Ends
	FROM 	CONSOLIDATEDTXNTBL C,GORECONDETAILSTBL_CUSTOM B,CONSOLIDATEDTXNTBL_CUSTOM CC,FUNDDEMOGRAPHICSTBL F
	WHERE 	C.TRANSACTIONTYPE = NVL(TRANSACTIONTYPE_IN,C.TRANSACTIONTYPE)
	AND 	C.TRANSACTIONDATE <= TRANSACTIONDATE_IN 
	AND		C.TRANSACTIONNUMBER = NVL(TRANSACTIONNUMBER_IN,C.TRANSACTIONNUMBER) 
	AND		C.FUNDID = NVL(FUNDID_IN,C.FUNDID) 
	AND 	C.FUNDID = F.FUNDID
	--HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Starts
	AND 	B.GONUMBER= NVL(IPGONUMBER,B.GONUMBER)
	--HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Ends
	AND 	F.AUTH_STAT = 'A' 
	AND 	F.LATESTRULE <> 0 
	AND 	C.OLDTRANSACTIONNUMBER IS NULL 
	AND		C.TXNMODIFIED = 0 
	AND 	C.ALLOTEDFLAG = 'N' 
	AND 	C.EXCHANGERATESTATUS = 'I'
	--Pranath@UAT/692 Changes 23-AUG-19 Starts
	--AND 	B.TRANSACTIONNUMBER = C.TRANSACTIONNUMBER
	AND 	(B.TRANSACTIONNUMBER  = C.TRANSACTIONNUMBER
	OR     (C.TRANSACTIONTYPE = '02' AND C.REFTYPE = 'PS' AND C.REFERENCENUMBER = B.TRANSACTIONNUMBER))
	--Pranath@UAT/692 Changes 23-AUG-19 Ends
	AND 	C.TRANSACTIONNUMBER = CC.TRANSACTIONNUMBER
	AND EXISTS(	SELECT 1
				From GOTRADINGDETAILTBL_CUSTOM A
				WHERE A.GONumber = B.GONumber
				and Mismatchstatus <> 'GNS');

	PROCEDURE DBG(P_MSG VARCHAR2) IS
	L_MSG VARCHAR2(32767);
	BEGIN
	L_MSG := 'SpEnrichTxnExchRate_h_Custom ==>' || P_MSG;
	DEBUG.PR_DEBUG('UT', L_MSG);
	END DBG;
BEGIN 


	DBG('Inside SpEnrichTxnExchRate_h_Custom');
	DBG('ipKeyString-->' || IPKEYSTRING);
	DBG('ipTxnType-->' || IPTXNTYPE);

	IF IPTXNTYPE IS NULL AND IPTRANSACTIONNUMBER IS NOT NULL THEN
		T_TRANSACTIONTYPE := SUBSTR(IPTRANSACTIONNUMBER, 1, 2);
	ELSE
		T_TRANSACTIONTYPE := IPTXNTYPE;
	END IF;

	DBG('Extracted TransactionType-->' || T_TRANSACTIONTYPE);

	IF TXN_TABTYPE_ARRAY.COUNT > 0 THEN
		TXN_TABTYPE_ARRAY.DELETE;
	END IF;

	IF C_CONSTXNTBL%ISOPEN THEN
		CLOSE C_CONSTXNTBL;
	END IF;
	
	FOR EACHCURR IN ALLCURRENCY LOOP
		PKGCURRCODE(RECCount) := EACHCURR;
		RECCount := RECCount + 1;
		DBG('RECCount :' || RECCount);
	END LOOP;
	 --HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Starts
	FOR EACHREC IN C_CONSTXNTBL(T_TRANSACTIONTYPE,IPAPPDATE,IPTRANSACTIONNUMBER,IPFUNDID,IPGONUMBER) LOOP
	 --HSBC :: TAO :: ITS#307 :: NAVTIKA :: 24-OCT-24 :: Ends
		--BEGIN
		DBG('TransactionNumber--->' || EACHREC.TRANSACTIONNUMBER);
		DBG('TransactionType---->' || EACHREC.TRANSACTIONTYPE);
		DBG('ipAppDate---->' || IPAPPDATE);
		BEGIN
			SELECT TS.ALLOCATIONLAG INTO T_ALLOC_LAG
			FROM TXNPROCESSINGRULESTBL TS , FUNDDEMOGRAPHICSTBL FS
			WHERE TS.FUNDID = EACHREC.FUNDID 
			AND FS.FUNDID = EACHREC.FUNDID  
			AND  FS.LATESTRULE <> 0 
			AND FS.RULEEFFECTIVEDATE = TS.RULEEFFECTIVEDATE 
			AND  TS.TRANSACTIONTYPE = EACHREC.TRANSACTIONTYPE ;
		EXCEPTION
		WHEN OTHERS THEN
			T_ALLOC_LAG := 0;
		END;

		IF  (EACHREC.TRANSACTIONDATE + T_ALLOC_LAG )  <= IPAPPDATE  THEN
			SELECT a.FUNDBASECURRENCY 
			INTO G_FUNDBASECURRENCY
			FROM FUNDDEMOGRAPHICSTBL a
			WHERE a.FUNDID = EACHREC.FUNDID AND a.LATESTRULE <> 0 AND
			a.FUNDENABLED <> 0 AND a.AUTH_STAT = 'A';

			IF EACHREC.TRANSACTIONCURRENCY <> G_FUNDBASECURRENCY THEN
			/*	IF EACHREC.TRANSACTIONTYPE IN    ('01', '02', '06', '07', '08', '09', '10') THEN
					STRFROMCCY  := EACHREC.TRANSACTIONCURRENCY;
					STRTOCCY    := G_FUNDBASECURRENCY;
					-- STRSOURCEID := EACHREC.SOURCEID;
				ELSE
					STRFROMCCY := G_FUNDBASECURRENCY;
					STRTOCCY    := EACHREC.TRANSACTIONCURRENCY;
					-- STRSOURCEID := EACHREC.SOURCEID;
				END IF;*/
				IF EACHREC.TransactionType IN ('01','02','06','07','08','09','10') THEN
					IF EACHREC.RefType IN ('PS') AND EACHREC.COMMONDEALINGDATE IS NOT NULL THEN
						IF EACHREC.COMMONDEALINGDATE ='N' THEN  
							BEGIN
								Dbg('Selecting Exchange Rate for SICAV-SICAV transaction...'||EACHREC.TRANSACTIONCURRENCY);
								Select CASE
								WHEN EACHREC.TRANSACTIONCURRENCY = Nvl(A.UnitCurrency, EACHREC.TRANSACTIONCURRENCY) 
								THEN a.EXCHANGERATE
								ELSE 1/a.EXCHANGERATE
								END CASE
								INTO EACHREC.ExchangeRateApplied
								From GORECONDETAILSTBL_CUSTOM A,
									 GOTRADINGDETAILTBL_CUSTOM B
								Where B.TRANSACTIONNUMBER = EACHREC.TRANSACTIONNUMBER
								And A.GONumber = B.GONumber
								and Mismatchstatus <> 'GNS' ;
								Dbg('Exchange Rate for SICAV-SICAV ExchangeRateApplied...'||EACHREC.ExchangeRateApplied);
							EXCEPTION
								WHEN OTHERS THEN
									dbg('Exchange rate not available for the currency pair');
							END;
							IF EACHREC.ExchangeRateApplied IS NULL THEN
								dbg('Exchange rate not available for the currency pair');
							ELSE
								EACHREC.EXCHANGERATESTATUS :=  'C';
							END IF;
						END IF; 	
						IF EACHREC.COMMONDEALINGDATE ='Y' THEN
							BEGIN
								Dbg('Selecting Exchange Rate for SICAV-SICAV transaction...'||EACHREC.TRANSACTIONNUMBER);
								Select CASE
								WHEN EACHREC.TRANSACTIONCURRENCY = Nvl(A.UnitCurrency, EACHREC.TRANSACTIONCURRENCY) 
								THEN EXCHANGERATE
								ELSE 1/EXCHANGERATE
								END CASE
								INTO EACHREC.ExchangeRateApplied
								From GORECONDETAILSTBL_CUSTOM A,
								GOTRADINGDETAILTBL_CUSTOM B
								Where B.TRANSACTIONNUMBER = EACHREC.REFERENCENUMBER
								And A.GONumber = B.GONumber
								and Mismatchstatus <> 'GNS';
								IF EACHREC.ExchangeRateApplied IS NULL THEN
									dbg('Exchange rate not available for the currency pair');
								ELSE
									EACHREC.EXCHANGERATESTATUS :=  'C';
								END IF;	
							EXCEPTION
								WHEN OTHERS THEN
									dbg('Exchange rate not available for the currency pair');
							END;
						END IF;
						IF EACHREC.ExchangeRateApplied is not null AND EACHREC.transactionMode = 'A' THEN
							For j in PkgCurrCode.first ..PkgCurrCode.last loop
								if  PkgCurrCode(j).CurrencyCode = EACHREC.FundBaseCurrency then
									tRoundMethodForCcy  := PkgCurrCode(j).RoundOffTruncate;
									tNoOfDecimalsForCcy := PkgCurrCode(j).NoOfDecimals;
								end if;
							end loop;
							EACHREC.AmountApplied := sfCmnRound(EACHREC.TransactionCurrencyAmount * EACHREC.ExchangeRateApplied,tRoundMethodForCcy,tNoOfDecimalsForCcy);
						END IF;
					end if;
				ELSIF EACHREC.TransactionType IN ('03','04','05') THEN
					Dbg('Inside spWhenTxnFBCDiffer-Outflows');
					IF EACHREC.RefType IN ('PS') AND EACHREC.COMMONDEALINGDATE IS NOT NULL THEN
						BEGIN
							Dbg('Selecting Exchange Rate for SICAV-SICAV transaction...'||EACHREC.TRANSACTIONNUMBER);
							Dbg('Selecting Exchange Rate for SICAV-SICAV transaction...'||EACHREC.TRANSACTIONCURRENCY);
							Select CASE
							WHEN EACHREC.TRANSACTIONCURRENCY = Nvl(A.UnitCurrency, EACHREC.FundBaseCurrency) 
							THEN 1/A.EXCHANGERATE
							ELSE A.EXCHANGERATE
							END CASE								
							INTO EACHREC.ExchangeRateApplied
							From GORECONDETAILSTBL_CUSTOM A,GOTRADINGDETAILTBL_CUSTOM B
							Where B.TRANSACTIONNUMBER = EACHREC.TRANSACTIONNUMBER
							And A.GONumber = B.GONumber
							and Mismatchstatus <> 'GNS';					
							Dbg('Exchange Rate for SICAV-SICAV transaction...'||EACHREC.ExchangeRateApplied);
							IF EACHREC.ExchangeRateApplied IS NULL THEN
								dbg('Exchange rate not available for the currency pair');
							ELSE
								EACHREC.EXCHANGERATESTATUS :=  'C';
							END IF;				
						EXCEPTION
							WHEN OTHERS THEN
								Dbg('In When Others fof Selecting GO Number ...'||substr(sqlerrm,1,255));							
						END;
					end if;
					IF EACHREC.TransactionMode = 'A' THEN
						For j in PkgCurrCode.first ..PkgCurrCode.last loop
							if  PkgCurrCode(j).CurrencyCode = EACHREC.FundBaseCurrency then
								tRoundMethodForCcy  := PkgCurrCode(j).RoundOffTruncate;
								tNoOfDecimalsForCcy := PkgCurrCode(j).NoOfDecimals;
							end if;
						end loop;
						Dbg('Before rounding-Amount Applied'||EACHREC.AmountApplied);
						EACHREC.AmountApplied := sfCmnRound(EACHREC.TransactionCurrencyAmount/EACHREC.ExchangeRateApplied,tRoundMethodForCcy,tNoOfDecimalsForCcy);
						Dbg('After rounding-Amount Applied'||EACHREC.AmountApplied);
					END IF;
				END IF;	
				/*IF NVL(tstrRateType,'~') = 'B' THEN
					EACHREC.ExchangeRateSerialNo := tstrBuySRCSerialNo;
				ELSIF NVL(tstrRateType,'~') = 'S' THEN
					EACHREC.ExchangeRateSerialNo := tstrSellSRCSerialNo;
				ELSIF NVL(tstrRateType,'~') = 'D' THEN
					EACHREC.ExchangeRateSerialNo := tstrDerivedSRCSerialNo;
				END IF;*/
			
			END IF;	
			IF EACHREC.EXCHANGERATESTATUS <> 'I' THEN
					L_INDX := TXN_TABTYPE_ARRAY.COUNT + 1;
					TXN_TABTYPE_ARRAY(L_INDX) .EXCHANGERATESTATUS := EACHREC.EXCHANGERATESTATUS;
					TXN_TABTYPE_ARRAY(L_INDX) .AMOUNTAPPLIED := EACHREC.AMOUNTAPPLIED;
					TXN_TABTYPE_ARRAY(L_INDX) .EXCHANGERATEAPPLIED := EACHREC.EXCHANGERATEAPPLIED;
					--TXN_TABTYPE_ARRAY(L_INDX) .EXCHANGERATESERIALNO := EACHREC.ExchangeRateSerialNo;
					--TXN_TABTYPE_ARRAY(L_INDX) .EUROEQUIVALENT := T_EUROEQUIVALENT;
					TXN_TABTYPE_ARRAY(L_INDX) .TRANSACTIONNUMBER := EACHREC.TRANSACTIONNUMBER;
			END IF;
		END IF;
		/*EXCEPTION
			WHEN OTHERS THEN
			Dbg('in Exception');
		END;*/
	END LOOP;	
	IF TXN_TABTYPE_ARRAY.COUNT > 0 THEN
		FORALL I IN TXN_TABTYPE_ARRAY.FIRST .. TXN_TABTYPE_ARRAY.LAST
			UPDATE CONSOLIDATEDTXNTBL
			SET EXCHANGERATESTATUS   = TXN_TABTYPE_ARRAY(I).EXCHANGERATESTATUS,
				 AMOUNTAPPLIED        = TXN_TABTYPE_ARRAY(I).AMOUNTAPPLIED,
				 EXCHANGERATEAPPLIED  = TXN_TABTYPE_ARRAY(I).EXCHANGERATEAPPLIED
				 --,EXCHANGERATESERIALNO = TXN_TABTYPE_ARRAY(I).EXCHANGERATESERIALNO
				 --,EUROEQUIVALENT       = TXN_TABTYPE_ARRAY(I).EUROEQUIVALENT
		   WHERE TRANSACTIONNUMBER = TXN_TABTYPE_ARRAY(I).TRANSACTIONNUMBER 
		   AND EXCHANGERATESTATUS = 'I';
		TXN_TABTYPE_ARRAY.DELETE;
	END IF;		
	OPERRCODE    := 'I-SUCCESS';
	OPERRMESSAGE := 'Activity completed';
	Dbg('End of  
	SpEnrichTxnExchRate_h_Custom');
	RETURN;
	
EXCEPTION
	WHEN OTHERS THEN
		Dbg('In when others of SpEnrichTxnExchRate_h_Custom '||substr(sqlerrm,1,255));
		
    DBG('In When OTHERS EXCEPTION' || DBMS_UTILITY.FORMAT_ERROR_BACKTRACE);
    OPERRCODE    := 'I-FAIL';
    OPERRMESSAGE := SUBSTR(SQLERRM, 1, 240);
	TXN_TABTYPE_ARRAY.DELETE;
    --RETURN;
END SpEnrichTxnExchRate_h_Custom;
/