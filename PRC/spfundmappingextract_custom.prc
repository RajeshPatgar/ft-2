CREATE OR REPLACE PROCEDURE SpFundMappingExtract_Custom
(
	ipKeyString             IN      SPRESULTTBL.Keystring%TYPE					,
	ipUserID                IN      USERPROFILETBL.UserID%TYPE					,
	ipAMCID                 IN      EntityTbl.EntityID%TYPE						,
	ipAgentCode             IN      AgencyBranchTbl.AgentCode%TYPE				,
	ipBranchCode            IN      AgencyBranchTbl.BranchCode%TYPE				,
	ipModuleID              IN      VARCHAR2,
	ipSchemaName			IN		FcisSchemaLinkTbl.SchemaName%TYPE,
	opErrorCode				OUT		VARCHAR2
	)
AS
/***************************************************************************************************************************
**  This source is part of the FLEXCUBE-Investor Services Software System
**  and is copyrighted by i-flex solutions limited.
**  All rights reserved.  No part of this work may be reproduced,
**  stored in a retrieval system, adopted or transmitted in any form or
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
**  Copyright (c) 1995 - 2004 by
**  i-flex solutions limited.
**
** 	Procedure Name 		: SpFundMappingExtract_Custom
** 	Written by       	: Prem Prakash Dayal
** 	Date of creation 	: 27 July 2006
** 	File Name 			: SpFundMappingExtract_Custom.sql
** 	Module    			: Interface Exports
** 	Purpose				: This procedure would be used to extract the fund codes from FCIS.
**	Called From			: Online Execution of Interfaces and Scheduler.
**
** Changed By 			: Sumit Kumar
** Changed On 			: 11/05/2016
** Changed Reason		: --FCIS_12.1.0.0.0$HSBCHK_R1 HSBC Upgrade 
****************************************************************************************************************************/

tAppDate		SYSPARAMTBL.DateToDay%TYPE		;
PkgError   		SPRESULTTBL%ROWTYPE;

--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 Start
pkgAFSSpecific		NUMBER(1):=0;
--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 End

tRetainSGCPFUDFs			Clientctrytbl.FunctionApplicable%Type := 0;--Ashok@HSBC FCIS6.5 UAT/3186

CURSOR C_FundFetch	is
SELECT 	A.FundId
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
--, OtherInfo1 AS ExternalSystemCode
, AVsystem AS ExternalSystemCode  
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Alok :: 05-Jun-2018:: Starts
-- , decode(tRetainSGCPFUDFs,0,OtherInfo2,Otherinfo11) AS ExternalFundCode , AMCID--Ashok@HSBC FCIS6.5 UAT/3186
, AVFUNDCODE AS ExternalFundCode , AMCID
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Alok :: 05-Jun-2018:: End
--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 Start
, OtherInfo13 As AFSExternalFundCode
--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 End
--Offshore@HSBC FCIS6.5 CR2361 Start
, A.Fundidentificationnumber, B.Otherinfo14
--Offshore@HSBC FCIS6.5 CR2361 End
--Madhusoodanan@HSBC FCIS6.5 UAT/2123 Start
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
--,OtherInfo3
, AVsystem
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End
--Madhusoodanan@HSBC FCIS6.5 UAT/2123 End
--Vazeem@HSBC FCIS6.5 UAT/2236 Start
, A.FUNDBASECURRENCY
--Vazeem@HSBC FCIS6.5 UAT/2236 End
--Vazeem@HSBC FCIS6.5 UAT/3036 Start
--Venkat HSBC BS sprint 10 - BSTA-6841 - Start
--, Otherinfo12 As MFClassCode
, c.AVSHARECLASSCODE  As MFClassCode
--Venkat HSBC BS sprint 10 - BSTA-6841 - End
--Vazeem@HSBC FCIS6.5 UAT/3036 End
--FROM 	FundDemographicsTbl A , FundAddInfoTbl B 
FROM 	FundDemographicsTbl A , FundAddInfoTbl B ,FundCustomInfoTbl_Custom C
WHERE 	A.AUTH_STAT = 'A'
AND 	LatestRule <>0
AND 	A.FundId = B.FundId
AND 	B.AUTH_STAT = 'A'
AND 	B.RuleEffectiveDate = A.RuleEffectiveDate
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
AND 	C.FundId = A.FundId
AND 	C.RuleEffectiveDate = A.RuleEffectiveDate
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End

--Prem@HSBC FCIS6.3 UAT/393 on 17-Jan-2007 Starts
--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 Start
--AND		OtherInfo1 Is Not Null
--AND 	OtherInfo2 Is Not Null;
AND
--Madhusoodanan@HSBC FCIS6.5 UAT/2123 Start
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
--(pkgAFSSpecific <> 0 OR (OtherInfo1 Is Not Null AND decode(tRetainSGCPFUDFs,0,OtherInfo2,Otherinfo11) Is Not Null));--Ashok@HSBC FCIS6.5 UAT/3186 --Decode introduced.
-- (pkgAFSSpecific <> 0 OR (AVsystem Is Not Null AND decode(tRetainSGCPFUDFs,0,OtherInfo2,Otherinfo11) Is Not Null));--Ashok@HSBC FCIS6.5 UAT/3186 --Decode introduced.
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Alok :: 05-Jun-2018:: Starts
(pkgAFSSpecific <> 0 OR (AVsystem Is Not Null AND AVFUNDCODE Is Not Null));
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Alok :: 05-Jun-2018:: End
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End

--( (pkgAFSSpecific = 0 AND OtherInfo1 Is Not Null AND OtherInfo2 Is Not Null)
--OR
  --(pkgAFSSpecific <> 0 AND OtherInfo1 Is Not Null AND OtherInfo1 LIKE 'AVSG%'
  --AND OtherInfo3 Is Not Null AND OtherInfo13 Is Not Null
  --)
 --);
 --Madhusoodanan@HSBC FCIS6.5 UAT/2123 End
--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 End
--Prem@HSBC FCIS6.3 UAT/393 on 17-Jan-2007 Ends

tFundId			FundDemographicsTbl.FundId%Type;
tExtFundId		FundAddInfoTbl.OtherInfo2%Type;
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
--tExtSystemCode	FundAddInfoTbl.OtherInfo1%Type;
tExtSystemCode	FundCustomInfoTbl_Custom.AVsystem%Type;
--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
tSegmentCode	ModuleProfileSyn.ModuleId%Type;
tAMCId			FundDemographicsTbl.AMCID%Type;
tKeyString		SPRESULTTBL.Keystring%TYPE;
tSequenceNo		Number;
--Prem@HSBC FCIS6.3 UAT/414 on 07-Feb-2007 Starts
tExternalClassCode		GTAPFUNDMAPINTERFACETBL_CUSTOM.EXTERNALCLASSCODE%Type;
tExeternalBranchCode	GTAPFUNDMAPINTERFACETBL_CUSTOM.ExeternalBranchCode%Type;
--Prem@HSBC FCIS6.3 UAT/414 on 07-Feb-2007 Ends

--Madhusoodanan@HSBC FCIS6.5 UAT/2061 on 13-Jul-2009 Start
	tFPKey DEFAULTSTBL.FPKEY%TYPE;
--Madhusoodanan@HSBC FCIS6.5 UAT/2061 on 13-Jul-2009 End

--<HSBC J2EE Upgrade Debug Proc Added Sumit 06/MAY/2016 Starts>--	
	PROCEDURE Dbg(p_msg VARCHAR2)  IS
	  l_Msg     VARCHAR2(32767);
	BEGIN
	  IF debug.pkg_debug_on <> 2 THEN
		 l_Msg := 'SPFUNDMAPPINGEXTRACT_CUSTOM ==>'||p_Msg;
		 Debug.Pr_Debug('UT' ,l_Msg);
	  END IF;
	END Dbg;
--<HSBC J2EE Upgrade Debug Proc Added Sumit 06/MAY/2016 Stops>--

BEGIN

	tFundId					:=	Null;
	tExtFundId				:= 	Null;
	tExtSystemCode			:= 	Null;
	tSegmentCode			:= 	Null;
	tAMCId					:= 	Null;
	tSequenceNo				:= 	0;
	tKeyString				:= 	ipKeyString;
	tExternalClassCode		:= Null;
	opErrorcode    			:= 'I-SUCCESS';
	PkgError.TableName     	:= 'GTAPFUNDMAPINTERFACETBL_CUSTOM';
	PkgError.Description   	:= ' ';
	PkgError.ProcedureName 	:= 'SpFundMappingExtract_Custom';
	PkgError.ErrorNumber   	:=  20056;

	--Madhusoodanan@HSBC FCIS6.5 UAT/2061 on 13-Jul-2009 Start
	BEGIN
		SELECT FPKEY INTO tFPKey  FROM DEFAULTSTBL
		WHERE FPKEY LIKE 'FMG%';
	EXCEPTION WHEN OTHERS THEN
		tFPKey := ipModuleID;
	END;
	--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 Start
	--spCMNCheckClientCtry('AFSSPECIFIC', pkgAFSSpecific, ipModuleID);
	spCMNCheckClientCtry('AFSSPECIFIC', pkgAFSSpecific, tFPKey);
	--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 End
	--Madhusoodanan@HSBC FCIS6.5 UAT/2061 on 13-Jul-2009 End
	Dbg('ipModuleID' || ipModuleID);
	Dbg('tFPKey' || tFPKey);
	spCmnCheckClientCtry('RETAINSGCPFUDFS', tRetainSGCPFUDFs, tFPKey); --Ashok@HSBC FCIS6.5 UAT/3186
	Dbg('tRetainSGCPFUDFs' || tRetainSGCPFUDFs);
	IF C_FundFetch%ISOPEN Then
		Close	C_FundFetch;
	END IF;
	FOR EachRec	in C_FundFetch	Loop
		BEGIN
			Dbg('*1');
			Dbg('EachRec.ExternalFundCode' || EachRec.ExternalFundCode);
			tFundId			:=	EachRec.FundId;
			--Madhusoodanan@HSBC FCIS6.5 UAT/2123 Commented the below condition to reorganize it to below
			--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 Start
			--IF pkgAFSSpecific <> 0 THEN
			--	tExtFundId		:= 	EachRec.AFSExternalFundCode;
			--ELSE
			--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 End
			--	tExtFundId		:= 	EachRec.ExternalFundCode;
			--END IF;

			--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 Start
			IF pkgAFSSpecific <> 0 THEN
				--Madhusoodanan@HSBC FCIS6.5 UAT/2123 Start
				IF (EachRec.ExternalSystemCode LIKE 'AVSG%'
				        --FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: Starts
						--AND EachRec.OtherInfo3 Is Not Null
						AND EachRec.AVsystem Is Not Null
						--FCIS_12.4.0.0.0$HSBCHK_R6 :: UDF changes :: Chandrakanth :: 22-March-2018:: End
						AND EachRec.AFSExternalFundCode Is Not Null
					) THEN
					tExtFundId		:= 	EachRec.AFSExternalFundCode;
				--Madhusoodanan@HSBC FCIS6.5 UAT/2123 End
					tExtSystemCode	:= 	'IMS'; --hard coded for AFS
				--Madhusoodanan@HSBC FCIS6.5 UAT/2123 Start
				ELSE
					tExtSystemCode	:= 	'OTHERS'; --hard coded for AFS
					tExtFundId		:= NULL;
				END IF;
				--Madhusoodanan@HSBC FCIS6.5 UAT/2123 End
			ELSE
			--Offshore@HSBC FCIS6.5 UAT/2044 2/7/2009 End
				tExtSystemCode	:= 	EachRec.ExternalSystemCode;
				--Madhusoodanan@HSBC FCIS6.5 UAT/2123 Start
				tExtFundId		:= 	EachRec.ExternalFundCode;
				--Madhusoodanan@HSBC FCIS6.5 UAT/2123 Start
			END IF;

			tAMCId			:= 	EachRec.AMCID;

			Dbg('*2');
			SELECT INSTALLEDENTITYID INTO tSegmentCode FROM  FCISINSTALLEDENTITYTBL	WHERE 	ROWNUM=1;
			--Prem@HSBC FCIS6.3 UAT/414 on 07-Feb-2007 Starts
			IF	tExtSystemCode	= 'IMS' Then
				tExeternalBranchCode	:= Null;
			ELSIF	tExtSystemCode	= 'IFAS' Then
				tExeternalBranchCode	:= Substr(tExtFundId ,3,3);
			ELSE
				Begin
					Select 	FCISCODE
					Into	tExeternalBranchCode
					From 	FCISDATAMAPPINGTBL
					Where	ExternalSystem = 'FUNDMAPPING'
					And		CodeDescription	= tExtSystemCode
					And		ExternalSystemCode = tSegmentCode;
				Exception
					When Others Then
						tExeternalBranchCode	:= Null;
				End ;
			END IF;

			IF tExtSystemCode	= 'IFAS' Then
				tExternalClassCode	:= 	Substr(tExtFundId ,15,1);
				--Prem@HSBC FCIS6.3 UAT/420 on 22-Feb-2007 Starts
				tExtFundId	:= Substr(tExtFundId ,3,12);
				--Prem@HSBC FCIS6.3 UAT/420 on 22-Feb-2007 Ends
			--Vazeem@HSBC FCIS6.5 UAT/3036 Start
			ELSIF tExtSystemCode	= 'MF' THEN
				tExternalClassCode	:= EachRec.MFClassCode;
			--Vazeem@HSBC FCIS6.5 UAT/3036 End
			ELSE
				tExternalClassCode	:= Null;
			End IF;
			--Prem@HSBC FCIS6.3 UAT/414 on 07-Feb-2007 Ends

			--Rakesh@HSBC PROD/3280 Start
			--This fix is to truncate the length to match destination field lengths for AI4 fund data extract.
			tExtSystemCode := substr(tExtSystemCode,1,10);
			tExtFundId := substr(tExtFundId,1,25);
			tExternalClassCode := substr(tExternalClassCode,1,10);
			--Rakesh@HSBC PROD/3280 End

				Insert into GTAPFUNDMAPINTERFACETBL_CUSTOM(	KEYSTRING,
													SEQUENCENO,
													TASYSTEMCODE,
													TASEGMENTCODE,
													TAAMCCODE,
													TAFUNDCODE,
													EXTERNALSYSTEMCODE,
													EXETERNALBRANCHCODE,
													EXTERNALFUNDCODE,
													EXTERNALCLASSCODE
													--Offshore@HSBC FCIS6.5 CR2361 Start
													,ISIN
													,PFSFUNDCODE
													--Offshore@HSBC FCIS6.5 CR2361 End
													--Vazeem@HSBC FCIS6.5 UAT/2236 Start
													,FUNDBASECURRENCY
													--Vazeem@HSBC FCIS6.5 UAT/2236 End
												)
										Values
												(	tKEYSTRING,
													tSEQUENCENO,
													'FCIS',
													tSegmentCode,
													tAMCId,
													tFundId,
													tExtSystemCode,
													--'035',
													tExeternalBranchCode ,
													---Prem@HSBC FCIS6.3 UAT/414 on 07-Feb-2007
													tExtFundId,
													--'A'
													tExternalClassCode
													---Prem@HSBC FCIS6.3 UAT/414 on 07-Feb-2007
													--Offshore@HSBC FCIS6.5 CR2361 Start
													--Madhusoodanan@HSBC FCIS6.5 UAT/2299 05-Feb-2009 Start
													--,EachRec.Fundidentificationnumber
													,SUBSTR(EachRec.Fundidentificationnumber,1,12)
													--Madhusoodanan@HSBC FCIS6.5 UAT/2299 End
													,EachRec.Otherinfo14
													--Offshore@HSBC FCIS6.5 CR2361 End
													--Vazeem@HSBC FCIS6.5 UAT/2236 Start
													,EachRec.FUNDBASECURRENCY
													--Vazeem@HSBC FCIS6.5 UAT/2236 End

												);
						Dbg('*4');
			tSequenceNo		:= tSequenceNo+1;
		EXCEPTION
			WHEN OTHERS THEN
				Dbg('*5'||SQLERRM);
				opErrorCode    			:= 'I-FAIL';
				PkgError.TableName     	:= 'FundMapping Extract';
				PkgError.Description   	:= ' ';
				PkgError.ProcedureName 	:= 'SpFundMappingExtract_Custom';
				PkgError.ErrorNumber   	:=  20056;
		END;
END LOOP;
COMMIT;
EXCEPTION
	WHEN OTHERS THEN
		Dbg('*6'||SQLERRM);
		opErrorCode    			:= 'I-FAIL';
		PkgError.TableName     	:= 'FundMapping Extract';
		PkgError.Description   	:= ' ';
		PkgError.ProcedureName 	:= 'SpFundMappingExtract_Custom';
		PkgError.ErrorNumber   	:=  20056;

spInsertResultTbl('I-SUCCESS', '',' Activity Completed ','SpFundMappingExtract_Custom',ipKeystring,20056);
COMMIT;
END SpFundMappingExtract_Custom;
/