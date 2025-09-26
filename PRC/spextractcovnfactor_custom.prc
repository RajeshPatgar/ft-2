CREATE OR REPLACE PROCEDURE SpExtractConFactorRatio_Custom(ipModuleId IN VARCHAR2)
IS
/***************************************************************************
**  PACKAGE Name            : SpExtractConFactorRatio_Custom
**  Written by              : Raman
**  Date of creation        : 10-Sep-2018
**  File Name               : SpExtractConFactorRatio_Custom.sql
**  Module                  : AGY
**
**  This source is part of the FLEXCUBE-Investor Services Software System
**  and is copyrighted by i-flex solutions limited.
**  All rights reserved.  No part of this work may be reproduced,
**  stored in a retrieval system, adopted or transmitted in any Form or
**  by any means, electronic, mechanical, photographic, graphic,
**  optic recording or otherwise, translated in any language or
**  computer language, without the prior written permission of
**  i-flex solutions limited.
**
**  i-flex solutions limited.
**  10-11, SDF I, SEEPZ, Andheri (East),
**  MUMBAI - 400 096.
**  INDIA
**
**  Copyright (c) 2006 by
**  i-flex solutions limited.

**	Changed by                :   Raman
**	Change Date               :   10-Sep-2018
**	Change Reason             :   HSBC J2EE Upgrade
***************************************************************************/
--<HSBC J2EE Upgrade Debug Proc Added Sujith.M.G 01/FEB/2016 Starts>--
---Getting NAV Details
CURSOR c_FundPriceDtl(tFundId VARCHAR2, tConversionDate DATE)
IS
	SELECT DeclaredNAV 
	FROM FundPriceHdrTbl 
	WHERE Fundid = tFundId
		  AND EffectiveDate = tConversionDate
		  AND LatestPrice <> 0
		  AND Auth_Stat = 'A'; 

----Adhoc Details		  
CURSOR c_AdhocHdrDtls(tConversionDate DATE)
IS	
	Select 
	    A.ConversionDate
	   ,A.ReferenceNumber
       ,A.OrderrecDate
       ,A.OrderrecTime
       ,A.UnitholderId
       ,A.Maker_Id
       ,A.Maker_dt_stamp
       ,A.Checker_id
       ,A.Checker_dt_stamp
       ,A.Record_stat
       ,A.Once_auth
       ,A.Auth_stat
       ,A.Mod_no
    From ShareClassConvAdhocHdrTbl A
    WHERE A.ConversionDate = tConversionDate
    	  AND A.Auth_Stat = 'A';
		  
CURSOR c_AdhocDtledDtls(tReferenceNumber VARCHAR2, tUnitholderid VARCHAR2)
IS	
	Select 
	    A.ReferenceNumber
	   ,A.UnitholderId
	   ,A.FromFundId
       ,A.ToFundId
       ,A.UnitBalance
       ,A.G1units
       ,A.G2units
       ,A.ProvisionalUnitBalance
       ,A.BlockedunitBalance
       ,A.ConversionUnits
       ,A.ConvertedG1Units
       ,A.ConvertedG2Units
       ,A.ConversionFactor
       ,A.Status
       ,A.TxnCategory
       ,B.DerivedConvFactor
	   ,B.CalledFrom
    From ShareClassConvAdhocDetTbl A
        ,ShareClassConAdhcDetTbl_Custom B
    WHERE A.Unitholderid = B.Unitholderid
          AND A.ReferenceNumber = B.ReferenceNumber
          AND A.FromFundid = B.FromFundid
          AND A.ToFundId = B.ToFundId
		  AND A.ReferenceNumber = tReferenceNumber 
		  AND A.Unitholderid = tUnitholderid
	--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_23 :: GLOBALTA - 1485 :: Bikrant Amrit :: 28-Apr-2021 :: Starts
		  AND(
			 (PKGGLOBAL.GTAENABLED = 0) 
			 OR  
			 (PKGGLOBAL.SEGMENTID = 'FMG'
			 OR
			 (PKGGLOBAL.GTAENABLED = 1 AND A.FromFundid IN (SELECT FUNDID
												FROM FUNDPREFERENCEHDRTBL
												WHERE ONCE_AUTH = 'Y'
												AND RECORD_STAT = 'O'
												AND NVL(SEGMENTID,'FMG') = PKGGLOBAL.SEGMENTID))))
	;
	--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_23 :: GLOBALTA - 1485 :: Bikrant Amrit :: 28-Apr-2021 :: Ends

----Bulk Details		  
CURSOR c_BulkHdrDtls(tConversionDate DATE)
IS			  	  
  SELECT A.*,B.DerivedConvFactor
  FROM ShareClassConvBulkHdrTbl A,
  	   ShareClassConBulkHdrTbl_Custom B			 
  WHERE A.ConversionDate = B.ConversionDate
  	   AND A.FromFundId = B.FromFundId
  	   AND A.ToFundId = B.ToFundId
  	   AND A.ReferenceNumber = B.ReferenceNumber
  	   AND A.ConversionDate = tConversionDate
  	   AND A.Auth_Stat = 'A'
	    --FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_23 :: GLOBALTA - 1485 :: Bikrant Amrit :: 28-Apr-2021 :: Starts
    AND(
       (PKGGLOBAL.GTAENABLED = 0) 
       OR  
       (PKGGLOBAL.SEGMENTID = 'FMG'
       OR
       (PKGGLOBAL.GTAENABLED = 1 AND A.FromFundId IN (SELECT FUNDID
       									FROM FUNDPREFERENCEHDRTBL
       									WHERE ONCE_AUTH = 'Y'
       									AND RECORD_STAT = 'O'
       									AND NVL(SEGMENTID,'FMG') = PKGGLOBAL.SEGMENTID))))
	;
	--FCIS_14.4.0.0.0$HSBC_MINT :: Sprint_23 :: GLOBALTA - 1485 :: Bikrant Amrit :: 28-Apr-2021 :: Ends
	   
	   
CURSOR c_FundPriceCnt(tFundId VARCHAR2, tConversionDate DATE)
IS	   
  SELECT Count(*) 
  FROM FundPriceHdrTbl 
  WHERE Fundid = tFundId
  	    AND EffectiveDate = tConversionDate
  	    AND LatestPrice <> 0
        AND Auth_Stat = 'A';

	----Cursor Rowtype Declaration
	tbl_FromFundDtl 		c_FundPriceDtl%ROWTYPE;
	tbl_ToFundDtl 			c_FundPriceDtl%ROWTYPE;
	idx   					NUMBER := 0;
	jdx   					NUMBER := 0;
	PRAGMA 					AUTONOMOUS_TRANSACTION;
	tConversionDate     	ShareClassConvAdhocHdrTbl.ConversionDate%TYPE;
	tConvFactRatio      	ShareClassConAdhcDetTbl_Custom.DerivedConvFactor%TYPE;
	tToFundIdcnt	    	NUMBER;
	tFromFundIdcnt	    	NUMBER;
	tPreDerivedConvFactor	ShareClassConAdhcDetTbl_Custom.DerivedConvFactor%TYPE;
	tApptime        		VARCHAR2(50);
	tfinaldatetime  		TIMESTAMP;
	tChangeLogNo	    	NUMBER := 0;
	tChangeTime				TIMESTAMP;
	tAllocCount				NUMBER := 0;
	
	-----Adhoc Array Type Declaration
	TYPE ty_AdhocHdrDtls IS TABLE OF c_AdhocHdrDtls%ROWTYPE INDEX BY Simple_Integer;
	tbl_AdhocHdrDtls 	ty_AdhocHdrDtls;
	
	TYPE ty_AdhocDtledDtls IS TABLE OF c_AdhocDtledDtls%ROWTYPE INDEX BY Simple_Integer;
	tbl_AdhocDtledDtls 	ty_AdhocDtledDtls;
	
	-----Adhoc Array Type Declaration
	TYPE ty_BulkHdrDtls IS TABLE OF c_BulkHdrDtls%ROWTYPE INDEX BY Simple_Integer;
	tbl_BulkHdrDtls 	ty_BulkHdrDtls;
											   
	-----Bulk Array Type Declaration
	TYPE ty_BulkDetTbl IS TABLE OF ShareClassConvBulkDetTbl%ROWTYPE INDEX BY Simple_Integer;
    tbl_BulkDetTbl 		ty_BulkDetTbl;
	

PROCEDURE Dbg(p_msg VARCHAR2) IS
	l_Msg VARCHAR2(32767);
BEGIN
	l_Msg := 'SpExtractConFactorRatio_Custom ==> '||p_Msg;
	Debug.Pr_Debug('UT' ,l_Msg);
END Dbg;


----Share Class Adhoc Conversion Backup :: Star	 
PROCEDURE SpAdhocHistoryDtls(idx NUMBER, jdx NUMBER)
IS
BEGIN
	Dbg('*********************Inside Adhoc Backup Procedure :: Start*******************');
	Dbg('Inside 3333');	
    Dbg('idx :: '||idx);	
	Dbg('jdx :: '||jdx);
	-- Inserting Header Info
	tApptime := TO_CHAR(sfgetlocaltime(ipmoduleid => ipModuleId),'HH:MI:SS AM');
	tfinaldatetime := TO_DATE(tConversionDate||' '||TRIM(tApptime),'DD-MON-YY HH:MI:SS AM');
	Dbg('tfinaldatetime :: '||tfinaldatetime);
	IF jdx = 1 THEN
	---Fetching Last ChangeLogNo
	Dbg('Inserting Into ShreClsAdhHistoryHdrTbl_Custom');
	SELECT MAX(ChangeLogNo) INTO tChangeLogNo FROM ShreClsAdhHistoryHdrTbl_Custom;
		  
		INSERT INTO ShreClsAdhHistoryHdrTbl_Custom
		VALUES
		(
		 tbl_AdhocHdrDtls(idx).ConversionDate        
		,tbl_AdhocHdrDtls(idx).ReferenceNumber       
		,tbl_AdhocHdrDtls(idx).OrderrecDate          
		,tbl_AdhocHdrDtls(idx).OrderrecTime          
		,tbl_AdhocHdrDtls(idx).UnitholderId
		,NVL(tChangeLogNo,0) + 1
		,tFinalDateTime
		,tbl_AdhocHdrDtls(idx).Maker_id              
		,tbl_AdhocHdrDtls(idx).Maker_dt_stamp        
		,tbl_AdhocHdrDtls(idx).Checker_id            
		,tbl_AdhocHdrDtls(idx).Checker_dt_stamp      
		,tbl_AdhocHdrDtls(idx).Record_stat           
		,tbl_AdhocHdrDtls(idx).Once_auth             
		,tbl_AdhocHdrDtls(idx).Auth_stat             
		,tbl_AdhocHdrDtls(idx).Mod_no                
		);
	END IF;
	
	---Fetching Last ChangeLogNo
	SELECT MAX(ChangeLogNo) INTO tChangeLogNo FROM ShreClsAdhHistoryDtlTbl_Custom;
	Dbg('Inserting Into ShreClsAdhHistoryDtlTbl_Custom');
	-- Inserting Detail Info
	INSERT INTO ShreClsAdhHistoryDtlTbl_Custom
	VALUES
	(
	 tbl_AdhocHdrDtls(idx).ReferenceNumber
	,tbl_AdhocHdrDtls(idx).UnitholderId        
	,tbl_AdhocDtledDtls(jdx).FromFundId            
	,tbl_AdhocDtledDtls(jdx).ToFundId              
	,tbl_AdhocDtledDtls(jdx).Unitbalance           
	,tbl_AdhocDtledDtls(jdx).G1units               
	,tbl_AdhocDtledDtls(jdx).G2units               
	,tbl_AdhocDtledDtls(jdx).ProvisionalUnitBalance
	,tbl_AdhocDtledDtls(jdx).BlockedunitBalance    
    ,tbl_AdhocDtledDtls(jdx).ConversionUnits       
	,tbl_AdhocDtledDtls(jdx).ConvertedG1Units      
	,tbl_AdhocDtledDtls(jdx).ConvertedG2Units      
	,tbl_AdhocDtledDtls(jdx).ConversionFactor      
	,tbl_AdhocDtledDtls(jdx).DerivedConvFactor
	,tbl_AdhocDtledDtls(jdx).Status                
	,tbl_AdhocDtledDtls(jdx).TxnCategory
    ,tbl_AdhocDtledDtls(jdx).CalledFrom
    ,NVL(tChangeLogNo,0) + 1
	,tFinalDateTime
	);
	--COMMIT;
	Dbg('********Adhoc Backup Procedure :: End***********');
EXCEPTION
	WHEN OTHERS THEN
		Dbg('Failed while inserting data into ShreClsAdhHistoryHdrTbl_Custom :: '||SUBSTR(SQLERRM,1 ,255));
		spinsertresulttbl('I-FAIL'
		                  ,'ShreClsAdhHistoryHdrTbl_Custom'
						  ,SUBSTR(SQLERRM, 1, 255)
						  ,'SpExtractConFactorRatio_Custom'
						  ,'CONFACT'
						  ,20054
						 );
		COMMIT;
END SpAdhocHistoryDtls;
----Share Class Adhoc Conversion Backup :: End

----Share Class Bulk Conversion Backup :: Start
PROCEDURE SpBulkHistoryDtls(idx NUMBER)
IS
BEGIN
	Dbg('********Inside Bulk Backup Procedure :: Start***********'); 
	tChangeLogNo := 0;
	Dbg('Inside 4444');
	Dbg('idx :: '||idx);
	tApptime := to_char(sfgetlocaltime(ipmoduleid => ipModuleId),'HH:MI:SS AM');
	tfinaldatetime := to_date(tConversionDate||' '||trim(tApptime),'DD-MON-YY HH:MI:SS AM');
	
	-- Inserting Detail Info
	SELECT * BULK COLLECT INTO tbl_BulkDetTbl 
	FROM ShareClassConvBulkDetTbl 
	WHERE ReferenceNumber = tbl_BulkHdrDtls(idx).ReferenceNumber;
	Dbg('tbl_BulkDetTbl.Count :: '||tbl_BulkDetTbl.COUNT);
	IF tbl_BulkDetTbl.COUNT > 0 THEN
		Dbg('Inside 5555');
		jdx := 0;
		jdx := tbl_BulkDetTbl.FIRST;
		WHILE(jdx IS NOT NULL) LOOP
			--Dbg('Inside Bulk DtlTbl Loop tbl_BulkDetTbl(jdx) :: '||jdx);
			Dbg('Inserting Into ShreClsBlkHistoryDtlTbl_Custom :: '||jdx);
			---Fetching Last ChangeLogNo
			SELECT MAX(ChangeLogNo) INTO tChangeLogNo FROM ShreClsBlkHistoryDtlTbl_Custom;
			INSERT INTO ShreClsBlkHistoryDtlTbl_Custom
			VALUES
			(
			 tbl_BulkDetTbl(jdx).ReferenceNumber
			,tbl_BulkDetTbl(jdx).UnitholderId
			,NVL(tChangeLogNo,0) + 1
			,tFinalDateTime
			);
		jdx := tbl_BulkDetTbl.NEXT(jdx);
		END LOOP;
	END IF;
	
	---Fetching Last ChangeLogNo
	SELECT MAX(ChangeLogNo) INTO tChangeLogNo FROM ShaeClsBlkHistoryHdrTbl_Custom;
	-- Inserting Header Info
	Dbg('Inserting Into ShaeClsBlkHistoryHdrTbl_Custom');
	INSERT INTO ShaeClsBlkHistoryHdrTbl_Custom
	VALUES
	(
	 tbl_BulkHdrDtls(idx).ConversionDate
	,tbl_BulkHdrDtls(idx).ReferenceNumber
	,tbl_BulkHdrDtls(idx).RestrictiveList
	,tbl_BulkHdrDtls(idx).FromFundId
	,tbl_BulkHdrDtls(idx).ToFundId
	,tbl_BulkHdrDtls(idx).DerivedConvFactor
	,tbl_BulkHdrDtls(idx).OrderrecDate
	,tbl_BulkHdrDtls(idx).OrderrecTime
	,NVL(tChangeLogNo,0) + 1
	,tFinalDateTime
	,tbl_BulkHdrDtls(idx).Status
	,tbl_BulkHdrDtls(idx).TxnCategory
	,tbl_BulkHdrDtls(idx).Maker_id
	,tbl_BulkHdrDtls(idx).Maker_dt_stamp
	,tbl_BulkHdrDtls(idx).Checker_id
	,tbl_BulkHdrDtls(idx).Checker_dt_stamp
	,tbl_BulkHdrDtls(idx).Record_stat
	,tbl_BulkHdrDtls(idx).Once_auth
	,tbl_BulkHdrDtls(idx).Auth_stat
	,tbl_BulkHdrDtls(idx).Mod_no
	);		
	--COMMIT;
	Dbg('********Bulk Backup Procedure :: End***********');
EXCEPTION
	WHEN OTHERS THEN
		Dbg('Failed while inserting data into ShareClassConBlkBkUpTbl_Custom :: '||SUBSTR(SQLERRM,1 ,255));
		spinsertresulttbl('I-FAIL'
		                  ,'ShareClassConBlkBkUpTbl_Custom'
						  ,SUBSTR(SQLERRM, 1, 255)
						  ,'SpExtractConFactorRatio_Custom'
						  ,'CONFACT'
						  ,20054
						 );
		COMMIT;
END SpBulkHistoryDtls;
	----Share Class Bulk Conversion Backup :: End	

BEGIN
    Dbg('Inside SpExtractConFactorRatio_Custom');
    SELECT a.DateToday INTO tConversionDate FROM Sysparamtbl a;
	Dbg('tConversionDate :: '||tConversionDate);
	Dbg('ipModuleId :: '||ipModuleId);
    Dbg('********************************Inside Adhoc Info :: Start ****************************************');
	Dbg('Inside 2222');
	idx := 0;
    	-------Fetching Adhoc Header Info
    	IF c_AdhocHdrDtls%ISOpen THEN
    	CLOSE c_AdhocHdrDtls;
    	END IF;

    	OPEN c_AdhocHdrDtls(tConversionDate);
    	FETCH c_AdhocHdrDtls BULK COLLECT INTO tbl_AdhocHdrDtls;
    	CLOSE c_AdhocHdrDtls;
    	
    	DBG('tbl_AdhocHdrDtls.Count :: '||tbl_AdhocHdrDtls.COUNT);
    	 If tbl_AdhocHdrDtls.COUNT > 0 THEN
    	 Idx := tbl_AdhocHdrDtls.FIRST;
    		WHILE(Idx IS NOT NULL) LOOP
				Dbg('tbl_AdhocHdrDtls(idx).ReferenceNumber :: '||tbl_AdhocHdrDtls(idx).ReferenceNumber);
				Dbg('tbl_AdhocHdrDtls(idx).UnitholderId :: '||tbl_AdhocHdrDtls(idx).UnitholderId);
				
				-------Fetching Adhoc Details Info
    	        IF c_AdhocDtledDtls%ISOpen THEN
    	        CLOSE c_AdhocDtledDtls;
    	        END IF;
    	        
    	        OPEN c_AdhocDtledDtls(tbl_AdhocHdrDtls(idx).ReferenceNumber, tbl_AdhocHdrDtls(idx).UnitholderId);
    	        FETCH c_AdhocDtledDtls BULK COLLECT INTO tbl_AdhocDtledDtls;
    	        CLOSE c_AdhocDtledDtls;
				
				DBG('tbl_AdhocHdrDtls.Count :: '||tbl_AdhocDtledDtls.COUNT);
				If tbl_AdhocDtledDtls.COUNT > 0 THEN
				jdx := 0;
				jdx := tbl_AdhocDtledDtls.FIRST;
					WHILE(jdx IS NOT NULL) LOOP
						Dbg('tbl_AdhocHdrDtls(jdx).FromFundId :: '||tbl_AdhocDtledDtls(jdx).FromFundId);
						Dbg('tbl_AdhocHdrDtls(jdx).ToFundId :: '||tbl_AdhocDtledDtls(jdx).ToFundId);
						
						--Transaction is already alloted
						tAllocCount := 0;
                        SELECT COUNT(*) INTO tAllocCount
                        FROM Consolidatedtxntbl A
                        WHERE A.Reftype = 'SA'
							  And A.Allotedflag = 'Y'
                              AND A.FundId = tbl_AdhocDtledDtls(jdx).FromFundId
                              AND A.ToFundId = tbl_AdhocDtledDtls(jdx).ToFundId
                              AND A.Referencenumber = tbl_AdhocHdrDtls(idx).ReferenceNumber
                              AND A.unitholderid = tbl_AdhocHdrDtls(idx).UnitholderId
							  AND A.DateAlloted IS NOT NULL;
						IF tAllocCount = 0 THEN	 ----Transaction is already alloted check :: Start
							--- Calculating Conversion Ratio and Taking Backaup
							---Fetching Count based on latest effective date NAV
							IF c_FundPriceCnt%ISOpen THEN
							CLOSE c_FundPriceCnt;
							END IF;
							OPEN c_FundPriceCnt(tbl_AdhocDtledDtls(jdx).FromFundId, tConversionDate);
							FETCH c_FundPriceCnt INTO tFromFundIdcnt;
							CLOSE c_FundPriceCnt;
							Dbg('tFromFundIdcnt :: '||tFromFundIdcnt); 
							---Fetching Count based on latest effective date NAV
							IF c_FundPriceCnt%ISOpen THEN
							CLOSE c_FundPriceCnt;
							END IF;
							OPEN c_FundPriceCnt(tbl_AdhocDtledDtls(jdx).ToFundId, tConversionDate);
							FETCH c_FundPriceCnt INTO tToFundIdcnt;
							CLOSE c_FundPriceCnt;
							Dbg('tToFundIdcnt :: '||tToFundIdcnt); 
							
							--Validating based on latest NAV
							IF (tFromFundIdcnt > 0 AND tToFundIdcnt > 0) THEN
								---Closing Cursor if Cursor is Open
								IF c_FundPriceDtl%ISOpen THEN
								CLOSE c_FundPriceDtl;
								END IF;
								---Fetching From Fund NAV
								OPEN c_FundPriceDtl(tbl_AdhocDtledDtls(jdx).FromFundId, tConversionDate);
								FETCH c_FundPriceDtl INTO tbl_FromFundDtl;
								CLOSE c_FundPriceDtl;
								---Closing Cursor if Cursor is Open
								IF c_FundPriceDtl%ISOpen THEN
								CLOSE c_FundPriceDtl;
								END IF;
								---Fetching To Fund NAV
								OPEN c_FundPriceDtl(tbl_AdhocDtledDtls(jdx).ToFundId, tConversionDate );
								FETCH c_FundPriceDtl INTO tbl_ToFundDtl;
								CLOSE c_FundPriceDtl;
								
								---Calculating Conversion Factor
								Dbg('tbl_FromFundDtl.DeclaredNAV :: '||tbl_FromFundDtl.DeclaredNAV);
								Dbg('tbl_ToFundDtl.DeclaredNAV :: '||tbl_ToFundDtl.DeclaredNAV);
								
								tConvFactRatio := '1:'||TO_CHAR(ROUND(NVL(tbl_FromFundDtl.DeclaredNAV,0)
																	/NVL(tbl_ToFundDtl.DeclaredNAV,0),8));
																	
								Dbg('tConvFactRatio :: '||tConvFactRatio);
								BEGIN
								--FCIS_12.4.0.0.0$HSBCUK_R1 :: Raman :: 25-Sep-2018 :: Start							 
								SELECT ChangeTime, DerivedConvFactor  Into tChangeTime, tPreDerivedConvFactor
								FROM ShreClsAdhHistoryDtlTbl_Custom
								WHERE ReferenceNumber = tbl_AdhocDtledDtls(jdx).ReferenceNumber
									  AND FromFundId = tbl_AdhocDtledDtls(jdx).FromFundId
									  AND ToFundId = tbl_AdhocDtledDtls(jdx).ToFundId
									  AND Unitholderid = tbl_AdhocDtledDtls(jdx).Unitholderid
								      AND ChangeTime = (Select MAX(A.ChangeTime) FROM ShreClsAdhHistoryHdrTbl_Custom A,
								                                                      ShreClsAdhHistoryDtlTbl_Custom B
								      										     WHERE A.ReferenceNumber = B.ReferenceNumber
								      												 AND A.Unitholderid = B.Unitholderid	
								      										         AND B.ReferenceNumber = tbl_AdhocDtledDtls(jdx).ReferenceNumber
								      							                     AND B.FromFundId = tbl_AdhocDtledDtls(jdx).FromFundId
								      							                     AND B.ToFundId = tbl_AdhocDtledDtls(jdx).ToFundId
								      							                     AND B.Unitholderid = tbl_AdhocDtledDtls(jdx).Unitholderid
								      												 AND A.ConversionDate = tConversionDate);
								--FCIS_12.4.0.0.0$HSBCUK_R1 :: Raman :: 25-Sep-2018 :: End
								EXCEPTION
										WHEN NO_DATA_FOUND THEN
										tPreDerivedConvFactor := NULL;
										Dbg('No data found Exception');
										WHEN OTHERS THEN
										tPreDerivedConvFactor := NULL;
										Dbg('When other Exception');
								END;
								Dbg('tChangeTime :: '||tChangeTime);
								Dbg('tPreDerivedConvFactor :: '||tPreDerivedConvFactor);
								---Checking Wheather Conversion Factor is changed From Values - If Changed the take backup and update
								IF (tPreDerivedConvFactor <> tConvFactRatio OR tPreDerivedConvFactor IS NULL) THEN
									----Calling backup Procedure
									SpAdhocHistoryDtls(idx, jdx);
								
									Dbg('Updating ShareClassConAdhcDetTbl_Custom');
									UPDATE ShareClassConAdhcDetTbl_Custom SET DerivedConvFactor = tConvFactRatio 
									WHERE FromFundId = tbl_AdhocDtledDtls(jdx).FromFundId
										AND ToFundId = tbl_AdhocDtledDtls(jdx).ToFundId
										AND Unitholderid = tbl_AdhocDtledDtls(jdx).Unitholderid
										AND ReferenceNumber = tbl_AdhocDtledDtls(jdx).ReferenceNumber;
								   
								   Dbg('Updating SHARECLASSCONVFACTORTBL');
								   --FCIS_12.4.0.0.0$HSBCUK_R2 :: Raman :: 23-Oct-2018 :: Start
								   UPDATE SHARECLASSCONVFACTORTBL SET ConversionFactor = tConvFactRatio
								   --FCIS_12.4.0.0.0$HSBCUK_R2 :: Raman :: 23-Oct-2018 :: End
								   WHERE FromFundId = tbl_AdhocDtledDtls(jdx).FromFundId
										AND ToFundId = tbl_AdhocDtledDtls(jdx).ToFundId
										AND ConversionDate = tConversionDate;
										
								END IF;
							END IF;
						END IF;  ----Transaction is already alloted check :: End
					jdx := tbl_AdhocDtledDtls.NEXT(jdx);
					END LOOP;
				END IF; --End Of Detail Info
    		  idx := tbl_AdhocHdrDtls.NEXT(idx);
    		END LOOP;
    	 END IF; --End Of Header Info
	COMMIT;
    Dbg('************************************* Inside Adhoc Info :: End ***************************************');
    	-----Batch Bulk BOD/EOD Run
	Dbg('************************************* Inside Bulk Info :: Start ***************************************');
	idx := 0;
    	IF c_BulkHdrDtls%ISOpen THEN
    	CLOSE c_BulkHdrDtls;
    	END IF;
    	---Fetching From Fund NAV
    	OPEN c_BulkHdrDtls(tConversionDate);
    	FETCH c_BulkHdrDtls BULK COLLECT INTO tbl_BulkHdrDtls;
    	CLOSE c_BulkHdrDtls;
    	
    	DBG('tbl_BulkHdrDtls.Count :: '||tbl_BulkHdrDtls.COUNT);
    	 If tbl_BulkHdrDtls.COUNT > 0 THEN
    	 Idx := tbl_BulkHdrDtls.FIRST;
    		WHILE(Idx IS NOT NULL) LOOP
				Dbg('tbl_BulkHdrDtls(idx).ReferenceNumber :: '||tbl_BulkHdrDtls(idx).ReferenceNumber);
    			Dbg('tbl_BulkHdrDtls(idx).FromFundId :: '||tbl_BulkHdrDtls(idx).FromFundId);
    			Dbg('tbl_BulkHdrDtls(idx).ToFundId :: '||tbl_BulkHdrDtls(idx).ToFundId);
				
				--Transaction is already alloted
				Select Count(*) Into tAllocCount
                FROM Consolidatedtxntbl A
                WHERE A.Reftype = 'SB'
					And A.Allotedflag = 'Y'
                    AND A.FundId = tbl_BulkHdrDtls(idx).FromFundId
                    AND A.ToFundId = tbl_BulkHdrDtls(idx).ToFundId
                    AND A.Referencenumber = tbl_BulkHdrDtls(idx).ReferenceNumber
					AND A.DateAlloted IS NOT NULL;
					
				IF tAllocCount = 0 THEN	 ----Transaction is already alloted check :: Start
					---Fetching Count based on latest effective date NAV
					IF c_FundPriceCnt%ISOpen THEN
					CLOSE c_FundPriceCnt;
					END IF;
					OPEN c_FundPriceCnt(tbl_BulkHdrDtls(idx).FromFundId, tConversionDate);
					FETCH c_FundPriceCnt INTO tFromFundIdcnt;
					CLOSE c_FundPriceCnt;
					Dbg('tFromFundIdcnt :: '||tFromFundIdcnt); 
					---Fetching Count based on latest effective date NAV
					IF c_FundPriceCnt%ISOpen THEN
					CLOSE c_FundPriceCnt;
					END IF;
					OPEN c_FundPriceCnt(tbl_BulkHdrDtls(idx).ToFundId, tConversionDate);
					FETCH c_FundPriceCnt INTO tToFundIdcnt;
					CLOSE c_FundPriceCnt;
					Dbg('tToFundIdcnt :: '||tToFundIdcnt);
					
					--Validating based on latest NAV
					IF tFromFundIdcnt > 0 AND tToFundIdcnt > 0 THEN
						---Closing Cursor if Cursor is Open
						IF c_FundPriceDtl%ISOpen THEN
						CLOSE c_FundPriceDtl;
						END IF;
						---Fetching From Fund NAV
						OPEN c_FundPriceDtl(tbl_BulkHdrDtls(idx).FromFundId, tConversionDate);
						FETCH c_FundPriceDtl INTO tbl_FromFundDtl;
						CLOSE c_FundPriceDtl;
						---Closing Cursor if Cursor is Open
						IF c_FundPriceDtl%ISOpen THEN
						CLOSE c_FundPriceDtl;
						END IF;
						---Fetching To Fund NAV
						OPEN c_FundPriceDtl(tbl_BulkHdrDtls(idx).ToFundId, tConversionDate);
						FETCH c_FundPriceDtl INTO tbl_ToFundDtl;
						CLOSE c_FundPriceDtl;
						
						---Calculating Conversion Factor
						Dbg('tbl_FromFundDtl.DeclaredNAV :: '||tbl_FromFundDtl.DeclaredNAV);
						Dbg('tbl_ToFundDtl.DeclaredNAV :: '||tbl_ToFundDtl.DeclaredNAV);
						
						tConvFactRatio := '1:'||TO_CHAR(ROUND(NVL(tbl_FromFundDtl.DeclaredNAV,0)
															   /NVL(tbl_ToFundDtl.DeclaredNAV,0),8));
															   
						Dbg('tConvFactRatio :: '||tConvFactRatio);
						
						BEGIN
						--FCIS_12.4.0.0.0$HSBCUK_R1 :: Raman :: 25-Sep-2018 :: Start				   
							SELECT ChangeTime, DerivedConvFactor  Into tChangeTime, tPreDerivedConvFactor
							FROM ShaeClsBlkHistoryHdrTbl_Custom
							WHERE ReferenceNumber = tbl_BulkHdrDtls(idx).ReferenceNumber
								  AND FromFundId = tbl_BulkHdrDtls(idx).FromFundId
								  AND ToFundId = tbl_BulkHdrDtls(idx).ToFundId
								  AND ConversionDate = tConversionDate
							      AND ChangeTime = (Select MAX(ChangeTime) FROM ShaeClsBlkHistoryHdrTbl_Custom 
							      										   WHERE ReferenceNumber = tbl_BulkHdrDtls(idx).ReferenceNumber
							      								                 AND FromFundId = tbl_BulkHdrDtls(idx).FromFundId
							      								                 AND ToFundId = tbl_BulkHdrDtls(idx).ToFundId
							      								                 AND ConversionDate = tConversionDate);
						--FCIS_12.4.0.0.0$HSBCUK_R1 :: Raman :: 25-Sep-2018 :: End										 
						EXCEPTION
								WHEN NO_DATA_FOUND THEN
								tPreDerivedConvFactor := NULL;
								Dbg('No data found Exception');
								WHEN OTHERS THEN
								tPreDerivedConvFactor := NULL;
								Dbg('When other Exception');
						END;
						Dbg('tChangeTime :: '||tChangeTime);
						Dbg('tPreDerivedConvFactor :: '||tPreDerivedConvFactor);
						---Checking Wheather Conversion Factor is changed From Values - If Changed the take backup and update
						IF (tPreDerivedConvFactor <> tConvFactRatio OR tPreDerivedConvFactor IS NULL) THEN
							----Calling backup Procedure
							SpBulkHistoryDtls(idx);
						
							Dbg('Updating ShareClassConBulkHdrTbl_Custom');
							UPDATE ShareClassConBulkHdrTbl_Custom SET DerivedConvFactor = tConvFactRatio 
							WHERE FromFundId = tbl_BulkHdrDtls(idx).FromFundId
								  AND ToFundId = tbl_BulkHdrDtls(idx).ToFundId
								  AND ConversionDate = tbl_BulkHdrDtls(idx).ConversionDate
								  AND ReferenceNumber = tbl_BulkHdrDtls(idx).ReferenceNumber;
						    
							Dbg('Updating SHARECLASSCONVFACTORTBL');
							--FCIS_12.4.0.0.0$HSBCUK_R2 :: Raman :: 23-Oct-2018 :: Start
							UPDATE SHARECLASSCONVFACTORTBL SET ConversionFactor = tConvFactRatio
							--FCIS_12.4.0.0.0$HSBCUK_R2 :: Raman :: 23-Oct-2018 :: End
							WHERE FromFundId = tbl_BulkHdrDtls(idx).FromFundId
								AND ToFundId = tbl_BulkHdrDtls(idx).ToFundId
								AND ConversionDate = tConversionDate;
						END IF;
					END IF;
				END IF;	 ----Transaction is already alloted check :: End
    		Idx := tbl_BulkHdrDtls.NEXT(Idx);	  
    		END LOOP;
    	END IF;
	COMMIT;
	Dbg('************************************* Inside Bulk Info :: End ***************************************');
	-- Inserting SucessLog
	Dbg('Success');
	spinsertresulttbl('I-SUCCESS'
	                  ,'SHARECLASSCONADHCDETTBL_CUSTOM'
					  ,SUBSTR(SQLERRM, 1, 255)
					  ,'SpExtractConFactorRatio_Custom'
					  ,'CONVFACT'
					  ,20056
					 );
	Dbg('End Of SpExtractConFactorRatio_Custom');				 
	COMMIT;
	RETURN;
EXCEPTION
	WHEN OTHERS THEN
		ROLLBACK;
		Dbg(SUBSTR(SQLERRM,1 ,255));
		spinsertresulttbl('I-FAIL'
		                  ,'SHARECLASSCONADHCDETTBL_CUSTOM'
						  ,SUBSTR(SQLERRM, 1, 255)
						  ,'SpExtractConFactorRatio_Custom'
						  ,'CONFACT'
						  ,20054
						 );
		COMMIT;
END SpExtractConFactorRatio_Custom;
/