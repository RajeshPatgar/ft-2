CREATE OR REPLACE Procedure SpGOSwift_Timeout_h_Custom AS


/******************************************************************************************
'This source is part of the Oracle FLEXCUBE Investor Servicing Software System AND is
'copyrighted by Oracle Financial Services Software Limited . All rights reserved.  No part of this
'work may be reproduced, stored in a retrieval system, adopted or transmitted
'in any form or by any means, electronic, mechanical, photographic, graphic, optic
'recording or otherwise, translated in any language or computer language, without
'the prior written permission of Oracle Financial Services Software Limited .
'
'Oracle Financial Services Software Limited .
'10-11, SDF I, SEEPZ, Andheri (East),
'Mumbai - 400 096.
'India
'
'Copyright © 1995-2015    Oracle Financial Services Software Limited .
*******************************************************************************************/
/******************************************************************************************
STORED PROCEDURE		:	SpGOSwift_Timeout_h_Custom
PURPOSE					:

CREATED BY			:	
CREATION DATE		:	
CREATION REASON		:	To check the Acknowledgement reveiced for the GO Swift txns Sent .
						Updated the Status as timeout IF the Acknowledgement is not received for timeout minutes.
						
  ** Last Modified By        : Navtika Narang
  ** Last Modified on        : 13-Aug-2024
  ** Last Modified reason    : HSBC : TAO : Sub-TA (Global Orders) : Change from Legal Entity to MANCOM
********************************************************************************************/

tTimeout NUMBER;
--tLegalEntity   GOTRADINGTBL_CUSTOM.LegalEntity%Type;
tManagementCompany   GOTRADINGTBL_CUSTOM.ManagementCompany%Type;
TYPE ARRAYTBL IS TABLE OF GOTRADINGTBL_CUSTOM.Gonumber%TYPE;
l_data ARRAYTBL;
TYPE VarTimemout is TABLE OF GOTradingMaintTbl_Custom%ROWTYPE ;
Tout_Data VarTimemout;
	
cursor GOtimeoutMaint IS
SELECT *
FROM gotradingmainttbl_custom WHERE Auth_Stat='A' ;

--Cursor SwTimeout (Timeout NUMBER , inLegalEntity GOTRADINGTBL_CUSTOM.LegalEntity%TYPE) IS
Cursor SwTimeout (Timeout NUMBER , inManagementCompany GOTRADINGTBL_CUSTOM.ManagementCompany%TYPE) IS
SELECT  Gonumber 
FROM GOTRADINGTBL_CUSTOM 
WHERE   gostatus='S' 
AND Goswiftdelivereddate  <SYSDATE - (Timeout/24 / 60) 
--AND LegalEntity= inLegalEntity;--SYSDATE- 15/(24*60) ;
AND ManagementCompany= inManagementCompany;--SYSDATE- 15/(24*60) ;

Begin
IsDebug.WriteLine('Inside GOSwift_Timeout : ' || SYSDATE );

	OPEN GOtimeoutMaint ;
	FETCH GOtimeoutMaint BULK COLLECT INTO Tout_Data;
	CLOSE GOtimeoutMaint;

	IF Tout_Data.COUNT > 0 THEN 
		FOR indx IN 1..Tout_Data.COUNT LOOP
		IsDebug.WriteLine('Tout_Data(indx).Timeout : ' || Tout_Data(indx).Timeout );
		IsDebug.WriteLine('Tout_Data(indx).Timeout : ' || Tout_Data(indx).Timeout );
		IsDebug.WriteLine('Tout_Data.COUNT : ' || Tout_Data.COUNT);

			--OPEN SwTimeout(Tout_Data(indx).Timeout,Tout_Data(indx).LegalEntity);
			OPEN SwTimeout(Tout_Data(indx).Timeout,Tout_Data(indx).ManagementCompany);
			FETCH SwTimeout BULK COLLECT INTO l_data ;
			CLOSE SwTimeout;

			IF l_data.COUNT > 0 THEN 
				isdebug.writeline('l_data.count :' ||l_data.count);
				--IsDebug.WriteLine('tTimeout: ' || tTimeout || ' tLegalEntity ' || tLegalEntity );
				IsDebug.WriteLine('tTimeout: ' || tTimeout || ' tManagementCompany ' || tManagementCompany );
				FORALL i IN l_data.FIRST..l_data.LAST
				   UPDATE GOTRADINGTBL_CUSTOM
				   SET Gostatus ='T' , Remarks ='Acknowledgement Not Received'
				   WHERE Gonumber=l_data(i) ;
			END IF;

		l_data.DELETE;

		END LOOP;
	END IF;

	Tout_Data.DELETE;

spInsertResultTbl('I-SUCCESS','','SpGOSwift_Timeout_h_Custom Successfully completed','SpGOSwift_Timeout_h_Custom ','SpGOSwift_Timeout_h_Custom'||SYSDATE,20000);

COMMIT;
EXCEPTION
WHEN OTHERS THEN 
	spInsertResultTbl('I-FAIL','',SQLERRM,'SpGOSwift_Timeout_h_Custom ','SpGOSwift_Timeout_h_Custom'||SYSDATE,20000);
    isdebug.writeline('Error in GOSwift_Timeout - '||SUBSTR(SQLERRM,1,100));
	COMMIT;
END ;
/