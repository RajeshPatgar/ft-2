CREATE Or REPLACE PROCEDURE spRecreateSequences_h_Custom(ipstrKeyString 		IN   SpResultTbl.KeyString%Type := Null)
AS

/*------------------------------------------------------------------------------------------
** This source is part of the Oracle FLEXCUBE Investor Servicing Software Product.
** Copyright © 1995 - 2011  Oracle and/Or its affiliates.  All rights reserved.
** 												
** No part of this work may be reproduced, stored in a retrieval system,
** adopted Or transmitted in any form Or by any means, electronic, mechanical, photographic, 
** graphic, optic recording Or otherwise, translated in any language Or computer language,
** without the prior written permission of Oracle and/Or its affiliates.
** 
** 
** Oracle Financial Services Software Limited.
** Oracle Park, Off Western Express Highway,
** Goregaon (East),
** Mumbai - 400 063, India.
------------------------------------------------------------------------------------------
*/

/******************************************************************************************
STORED PROCEDURE	:	spRecreateSequences_h_Custom
PURPOSE				:

CREATED BY			:	Sumit Kumar
CREATION DATE		:	22-Mar-2016
CHANGE LOG 			:	HSBC Upgrade - 12.1 - This is taken from HSBC 6.5 procedure with additional changes. This should be called just after spRecreateSequences EOD job.

** Last Modified By        : Keerthi Sagar
** Last modified on        : 01- Apr -2019
** Last modified reason    : To reset TDCC related sequences as part of R10 Release
** Search String		   : FCIS_12.4.0.0.0$HSBCHK_R10 :: DEV :: Keerthi
*******************************************************************************************/


tErrorTable				SPResultTbl.TableName%Type;
tErrorCode				SPResultTbl.ErrorCode%Type;
tStepDesc				Varchar2(2000):=NULL;
tSqlErr					Varchar2(2000):=Null;
tSQL					VARCHAR2(250);
tcount 					Number(10) := 0;
tHSBCSpecific			INT:=0;
tModuleID				DefaultsTbl.FPKey%Type;

CURSOR SeqTxn IS SELECT 'TXN' || TransactionCode || 'SEQ' SEQNAME,TransactionSerialNumber from TransactionTbl;
CURSOR SeqRef IS SELECT 'REF' || TransactionCode || 'SEQ' SEQNAME,TransactionSerialNumber from ReferenceTbl	;



PROCEDURE Dbg(p_msg VARCHAR2)  IS
l_Msg     VARCHAR2(32767);
BEGIN
l_Msg := 'spRecreateSequences_h_Custom ==>'||p_Msg;
Debug.Pr_Debug('UT' ,l_Msg);
END Dbg;

BEGIN

	FOR Each_Seq in SeqTxn LOOP

		IF REPLACE(REPLACE(Each_Seq.SEQNAME,'TXN'),'SEQ') = '43' THEN
			Dbg('Inside 43'||Each_Seq.SEQNAME);
			
			BEGIN
				tSQL := 'DROP SEQUENCE ' || Each_Seq.SEQNAME;
				EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
				WHEN others THEN
					tStepDesc := tStepDesc || 'DROP'||Each_Seq.SEQNAME;
					Dbg(SUBSTR(SQLERRM,1,200));
			END;

			BEGIN
				tSQL :=  'CREATE SEQUENCE ' || Each_Seq.SEQNAME || ' INCREMENT BY 1  NOCACHE   START WITH 1 NOMAXVALUE NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
				WHEN others THEN
					tStepDesc := tStepDesc ||'CREATE'||Each_Seq.SEQNAME;
					Dbg(SUBSTR(SQLERRM,1,200));
			END;
		END IF;

		--Sriram@HSBC UAT/316 Changes 21-Feb-2018 Starts
		--Resetting the sequence in EOD for HSBC as the Max Sequence allowed is "99999" due to Multiple AMC
		IF REPLACE(REPLACE(Each_Seq.SEQNAME,'TXN'),'SEQ') = 'KY' THEN
			Dbg('Inside KY'||Each_Seq.SEQNAME);
			
			BEGIN
				tSQL := 'DROP SEQUENCE ' || Each_Seq.SEQNAME;
				EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
				WHEN others THEN
					tStepDesc := tStepDesc || 'DROP'||Each_Seq.SEQNAME;
					Dbg(SUBSTR(SQLERRM,1,200));
			END;

			BEGIN
				--SAMEER@HSBC PROD Changes 17-AUG-2020  Create sequence to be reset to have MAXVALUE 9999999 from 99999 changes STARTS
				--tSQL :=  'CREATE SEQUENCE ' || Each_Seq.SEQNAME || ' MINVALUE 1 MAXVALUE 99999 START WITH 1 INCREMENT BY 1 CACHE 100 CYCLE';
				tSQL :=  'CREATE SEQUENCE ' || Each_Seq.SEQNAME || ' MINVALUE 1 MAXVALUE 9999999 START WITH 1 INCREMENT BY 1 CACHE 100 CYCLE';
				--SAMEER@HSBC PROD Changes 17-AUG-2020  Create sequence to be reset to have MAXVALUE 9999999 from 99999 changes ENDS
			EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
				WHEN others THEN
					tStepDesc := tStepDesc ||'CREATE'||Each_Seq.SEQNAME;
					Dbg(SUBSTR(SQLERRM,1,200));
			END;
		END IF;
		IF REPLACE(REPLACE(Each_Seq.SEQNAME,'TXN'),'SEQ') = 'DE' THEN
			Dbg('Inside DE'||Each_Seq.SEQNAME);
			
			BEGIN
				tSQL := 'DROP SEQUENCE ' || Each_Seq.SEQNAME;
				EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
				WHEN others THEN
					tStepDesc := tStepDesc || 'DROP'||Each_Seq.SEQNAME;
					Dbg(SUBSTR(SQLERRM,1,200));
			END;

			BEGIN
				tSQL :=  'CREATE SEQUENCE ' || Each_Seq.SEQNAME || ' MINVALUE 1 MAXVALUE 99999 START WITH 1 INCREMENT BY 2 CACHE 100 CYCLE';
			EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
				WHEN others THEN
					tStepDesc := tStepDesc ||'CREATE'||Each_Seq.SEQNAME;
					Dbg(SUBSTR(SQLERRM,1,200));
			END;
		END IF;
		--Sriram@HSBC UAT/316 Changes 21-Feb-2018 Ends

	END LOOP;

	
	FOR Each_Seq in SeqRef LOOP

		IF REPLACE(REPLACE(Each_Seq.SEQNAME,'REF'),'SEQ') = 'FR' THEN
			Dbg('Each_Seq.SEQNAME : ' || Each_Seq.SEQNAME);
			
			BEGIN
				tSQL := 'DROP SEQUENCE ' || Each_Seq.SEQNAME;
				EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'DROP'||Each_Seq.SEQNAME;
				Dbg(SUBSTR(SQLERRM,1,200));
			END;
			
			BEGIN
				tSQL :=  'CREATE SEQUENCE ' || Each_Seq.SEQNAME || ' INCREMENT BY 1 NOCACHE START WITH 1 NOMAXVALUE NOCYCLE ORDER';
				EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE'||Each_Seq.SEQNAME;
				Dbg(SUBSTR(SQLERRM,1,200));
			END;
			
			BEGIN
				tSQL := ' SELECT ' || Each_Seq.SEQNAME || '.NEXTVAL' || '  FROM DUAL';
				EXECUTE IMMEDIATE  tSQL ;
			EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'SELECT'||Each_Seq.SEQNAME;
				Dbg(SUBSTR(SQLERRM,1,200));
			END;
			
		END IF;

	END LOOP;

	Dbg(tStepDesc);

	BEGIN
		SELECT FPKEY  Into tModuleID
		FROM DefaultsTbl
		Where FPKEY = (SELECT 'FMG'||INSTALLEDENTITYID FROM FCISINSTALLEDENTITYTBL);
	EXCEPTION
		When NO_DATA_FOUND THEN
			tModuleId := NULL;
	END;
		
		--Madhusoodanan@HSBC FCIS6.3 UAT/372 on 12-Dec-2006 - Added the "IF NOT NULL condition"
	IF tModuleId IS NOT NULL THEN	
		spCMNCheckClientCtry('HSBCSPECIFIC', tHSBCSpecific, tModuleID);	
	END IF;	
		
		
	IF tHSBCSpecific <> 0 THEN
		BEGIN
			tSQL := 'DROP SEQUENCE CAINTERFACESEQ';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc || 'DROP CAINTERFACESEQ';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;

		BEGIN
			tSQL :=  'CREATE SEQUENCE CAINTERFACESEQ INCREMENT BY 1 CACHE 100  START WITH 1 NOMAXVALUE NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE CAINTERFACESEQ';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		BEGIN
			tSQL := 'DROP SEQUENCE ORBISINTERFACETXNSEQ';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc || 'DROP ORBISINTERFACETXNSEQ';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;

		BEGIN
			tSQL :=  'CREATE SEQUENCE ORBISINTERFACETXNSEQ INCREMENT BY 1 CACHE 100  START WITH 1 NOMAXVALUE NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE ORBISINTERFACETXNSEQ';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		BEGIN
			tSQL := 'DROP SEQUENCE ORBISXLSINTERFACETXNSEQ';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc || 'DROP ORBISXLSINTERFACETXNSEQ';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;

		BEGIN
			tSQL :=  'CREATE SEQUENCE ORBISXLSINTERFACETXNSEQ INCREMENT BY 1 CACHE 100  START WITH 1 NOMAXVALUE NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE ORBISXLSINTERFACETXNSEQ';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		BEGIN
			tSQL := 'DROP SEQUENCE PDOCINTERFACESEQ';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc || 'DROP PDOCINTERFACESEQ';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;

		BEGIN
			tSQL :=  'CREATE SEQUENCE PDOCINTERFACESEQ INCREMENT BY 1 CACHE 100  START WITH 1 NOMAXVALUE NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE PDOCINTERFACESEQ';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		--FCIS_12.4.0.0.0$HSBCHK_R10 :: DEV :: Keerthi starts
		BEGIN
			tSQL := 'DROP SEQUENCE TDCCDIVANNSEQ_CUSTOM';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc || 'DROP TDCCDIVANNSEQ_CUSTOM';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		BEGIN
			tSQL :=  'CREATE SEQUENCE TDCCDIVANNSEQ_CUSTOM MINVALUE 00000001 MAXVALUE 99999999 START WITH 00000001 INCREMENT BY 1 CACHE 100 NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE TDCCDIVANNSEQ_CUSTOM';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		BEGIN
			tSQL := 'DROP SEQUENCE TDCCDIVDISTSEQ_CUSTOM';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc || 'DROP TDCCDIVDISTSEQ_CUSTOM';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		BEGIN
			tSQL :=  'CREATE SEQUENCE TDCCDIVDISTSEQ_CUSTOM MINVALUE 00000001 MAXVALUE 99999999 START WITH 00000001 INCREMENT BY 1 CACHE 100 NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE TDCCDIVDISTSEQ_CUSTOM';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;		
		BEGIN
			tSQL := 'DROP SEQUENCE TDCCLIQEXTRACT_CUSTOM';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc || 'DROP TDCCLIQEXTRACT_CUSTOM';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		BEGIN
			tSQL :=  'CREATE SEQUENCE TDCCLIQEXTRACT_CUSTOM MINVALUE 00000001 MAXVALUE 99999999 START WITH 00000001 INCREMENT BY 1 CACHE 100 NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE TDCCLIQEXTRACT_CUSTOM';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;	
		BEGIN
			tSQL := 'DROP SEQUENCE TDCCMERGEREXTRACT_CUSTOM';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc || 'DROP TDCCMERGEREXTRACT_CUSTOM';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;
		BEGIN
			tSQL :=  'CREATE SEQUENCE TDCCMERGEREXTRACT_CUSTOM MINVALUE 00000001 MAXVALUE 99999999 START WITH 00000001 INCREMENT BY 1 CACHE 100 NOCYCLE ORDER';
			EXECUTE IMMEDIATE  tSQL ;
		EXCEPTION
			WHEN others THEN
				tStepDesc := tStepDesc ||'CREATE TDCCMERGEREXTRACT_CUSTOM';
				Dbg(SUBSTR(SQLERRM,1,200));
		END;		
		--FCIS_12.4.0.0.0$HSBCHK_R10 :: DEV :: Keerthi ends
	END IF;
	
	IF nvl(ipstrKeyString,'#') <> '#'  THEN
		spInsertResultTbl('I-SUCCESS','',SUBSTR(tStepDesc,1,250),'spRecreateSequences_h_Custom',ipstrKeyString,20056);
	END IF;
	

	COMMIT;
	RETURN;

	EXCEPTION
	WHEN NO_DATA_FOUND THEN
		ROLLBACK;
		Dbg(SUBSTR(SQLERRM,1,200));
		Dbg(tSQL);
		Dbg(tStepDesc);
		IF nvl(ipstrKeyString,'#') <> '#'  THEN
			spInsertResultTbl('I-FAIL','',SUBSTR(tStepDesc,1,250),'spRecreateSequences_h_Custom',ipstrKeyString,20054);
		END IF;
		COMMIT;
		RETURN;
	WHEN others THEN
		ROLLBACK;
		Dbg(SUBSTR(SQLERRM,1,200));
		Dbg(tSQL);
		Dbg(tStepDesc);
		IF nvl(ipstrKeyString,'#') <> '#'  THEN
			spInsertResultTbl('I-FAIL','',SUBSTR(tStepDesc,1,250),'spRecreateSequences_h_Custom',ipstrKeyString,20054);
		END IF;
		COMMIT;
		RETURN;
END spRecreateSequences_h_Custom;
/
