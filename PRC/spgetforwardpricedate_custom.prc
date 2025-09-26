create or replace procedure spgetforwardpricedate_custom(
												 iptxndate			in	sysparamtbl.datetoday%type
												, ipmoduleid		in	unitholdertbl.moduleid%type
												, ipfundid			in	funddemographicstbl.fundid%type
												, ippricefreq		in 	specificfundpricedatesetuptbl.pricefrequency%type  --'D', 'W', 'F', 'M', 'Q', 'H', 'Y'
												, ipcalendarbasis	in	holidaytbl.entitytype%type--'C', 'S', 'F'
												, ippricemonth		in	integer
												, ippriceweek		in	integer
												, ippriceday		in	integer
												, ipholidayrule		in	specificfundpricedatesetuptbl.holidayrule%type--'P' or 'A'
												, iplastworkingday	in	specificfundpricedatesetuptbl.lastworkingday%type
												, operrorcode 		out spresulttbl.errorcode%type
												, operrormsg		out spresulttbl.description%type
												, operrornumber		out spresulttbl.errornumber%type
												, operrorproc		out spresulttbl.procedurename%type
												, oppricedate		out sysparamtbl.datetoday%type
												)
as
/***************************************************************************
**  This source is part of the Oracle FLEXCUBE Investor Services Software System
**  and is copyrighted by Oracle Financial Services Software Limited.
**  All rights reserved.  No part of this work may be reproduced,
**  stored in a retrieval system, adopted or transmitted in any form or
**  by any means, electronic, mechanical, photographic, graphic,
**  optic recording or otherwise, translated in any language or
**  computer language, without the prior written permission of
**  Oracle Financial Services Software Limited.
**
**  Oracle Financial Services Software Limited.
**  10-11, SDF I, SEEPZ, Andheri (East),
**  MUMBAI - 400 096.
**  INDIA
**
**  Copyright ? 1995 - 2005 by
**  Oracle Financial Services Software Limited.
**
*****************************************************************************/
pkgerror				spresulttbl%rowtype;
pkpricefreq				specificfundpricedatesetuptbl.pricefrequency%type:=ippricefreq;
pkcalendarbasis			holidaytbl.entitytype%type:=ipcalendarbasis;
pkmonth					integer:=ippricemonth;
pkweek					integer:=ippriceweek;
pkday					integer:=ippriceday;
pkoutpricedate			sysparamtbl.datetoday%type;
pkfundid				funddemographicstbl.fundid%type:=ipfundid;
pkmoduleid				unitholdertbl.moduleid%type:=ipmoduleid;
pkholidayrule			specificfundpricedatesetuptbl.holidayrule%type:=ipholidayrule;
pktxndate				sysparamtbl.datetoday%type:=iptxndate;
pkpricewithweek			boolean:=true;
pklastworkingday		specificfundpricedatesetuptbl.lastworkingday%type:=iplastworkingday;
pkstartperiod			sysparamtbl.datetoday%type;
pkendperiod				sysparamtbl.datetoday%type;
pktxnstartperiod		date;
pktxnendperiod			date;
pkcurstartperiod		date;
pkcurendperiod			date;
pkpricefound			boolean:=false;
pkexitctr				number:=0;
pkHSBCSpecific			Number;
pkTempPriceDate 		sysparamtbl.datetoday%type;
pkTempPriceHoliday		NUMBER := 0;
pkTempPrevPrice			sysparamtbl.datetoday%type;

PROCEDURE Dbg(p_msg VARCHAR2)  IS
	l_Msg     VARCHAR2(32767);
BEGIN
	IF debug.pkg_debug_on <> 2 THEN
	l_Msg := 'utpks_utdfndpm_Custom ==>'||p_Msg;
	Debug.Pr_Debug('UT' ,l_Msg);
	END IF;
END Dbg;


function sfcalstartendperiod (ipFrequency varchar2, ipdate date, opstartperiod out date, opendperiod out date, ipChkWeekMnth boolean := false)
return boolean
IS

lvdate 			DATE;
tstartperiod	date;
tendperiod		date;

tfnstart		date;
tfnend			date;
twkstart		date;
twkend			date;

BEGIN

	lvDate := ipdate;

	IF ipFrequency = 'W' THEN
		tstartperiod	:= lvDate - to_number(to_char(lvDate,'D')) + 1;
		tendperiod		:= tstartperiod + 6;

		--Week starts from 1st of every month
		if ipChkWeekMnth then
			if to_number(to_char(lvdate, 'MM')) <> to_number(to_char(tstartperiod, 'MM')) then
				tstartperiod := last_day(tstartperiod)+1;
			end if;
		end if;
	ELSIF ipFrequency = 'F' THEN

		tfnstart := TRUNC(lvDate,'MM');
		loop

			--first fortnight
			twkstart := tfnstart;
			twkend := (twkstart - to_number(to_char(twkstart,'D'))) + 7;
			tfnend := twkend + 7;

			if ((tfnstart >= lvDate) or (lvDate<= tfnend)) then
				exit;
			end if;

			tfnstart := tfnend + 1;
			tfnend := tfnend + 14;

			if ((tfnstart >= lvDate) or (lvDate<= tfnend)) then
				exit;
			end if;

			tfnstart := last_day(tfnstart) + 1;

		end loop;

		tstartperiod	:= tfnstart;
		tendperiod		:= tfnend;

	ELSIF ipFrequency = 'M'THEN
		tstartperiod	:= TRUNC(lvDate,'MM');
		tendperiod		:= LAST_DAY(tstartperiod);
	ELSIF ipFrequency = 'Q'THEN
		tstartperiod	:= TRUNC(lvDate,'Q');
		tendperiod		:= ADD_MONTHS(tstartperiod,3) - 1 ;
	ELSIF ipFrequency = 'H'THEN
		IF TO_NUMBER(TO_CHAR(lvDate,'Q')) <= 2 THEN
			tstartperiod	:= Trunc(lvDate,'Y');
			tendperiod		:= ADD_MONTHS(tstartperiod,6) - 1;
		ELSE
			tstartperiod	:= ADD_MONTHS(TRUNC(lvDate,'Y'),6);
			tendperiod		:= ADD_MONTHS(tstartperiod,6) -1;
		END IF;
	ELSIF ipFrequency = 'Y' THEN
		tstartperiod	:= TRUNC(lvDate,'Y');
		tendperiod		:= ADD_MONTHS(tstartperiod,12) -1 ;
	END IF;

	IF tstartperiod IS NULL or tendperiod IS NULL THEN
		return false;
	END IF;

	Dbg('sfCalStartEndPeriod start period ---------> ' || to_char(tstartperiod,'dd-mon-yyyy'));
	Dbg('sfCalStartEndPeriod end period ---------> ' || to_char(tendperiod,'dd-mon-yyyy'));

	opstartperiod := tstartperiod;
	opendperiod	:= tendperiod;

	pkgerror.errorcode := 'I-SUCCESS';

	return true;

exception
	when others then
		pkgerror.errorcode 		:= 'E-SQLERR';
		pkgerror.description 	:= 'error in general exception of sfactualweek ' || substr(sqlerrm,1,100);
		pkgerror.errornumber 	:= '20058';
		pkgerror.procedurename 	:= 'sfCalStartEndPeriod';
		return false;
END sfCalStartEndPeriod;

function sfactualweek(p_date	sysparamtbl.datetoday%type
					)
return date
as
	success					exception;
	error					exception;

	ttempdate				sysparamtbl.datetoday%type;
	toutdate				sysparamtbl.datetoday%type;
	tstr					varchar2(20);
	tday					integer;
begin

	tstr 		:= to_char(p_date,'mm/yyyy');
	tstr 		:= '01/' || tstr;
	ttempdate 	:= to_date(tstr, 'dd/mm/yyyy');

	tday 		:= to_number(to_char(ttempdate,'D'));

	toutdate := p_date + (tday -1);

	if to_number(to_char(toutdate, 'MM')) <> to_number(to_char(p_date, 'MM')) then
		toutdate := last_day(ttempdate);
	end if;

	raise success;

exception
	when success then
		pkgerror.errorcode 		:= 'I-SUCCESS';
		return toutdate;
	when error then
		pkgerror.errorcode 		:= 'I-SUCCESS';
		return null;
	when others then
		pkgerror.errorcode 		:= 'E-SQLERR';
		pkgerror.description 	:= 'error in general exception of sfactualweek ' || substr(sqlerrm,1,100);
		pkgerror.errornumber 	:= '20058';
		pkgerror.procedurename 	:= 'sfactualweek';
		return null;
end sfactualweek;


function sfisinperiod(p_appdate				sysparamtbl.datetoday%type
						, p_systemdate		sysparamtbl.datetoday%type
						, p_frequency		specificfundpricedatesetuptbl.pricefrequency%type
						, p_pricewithweek	boolean
						)
return boolean
as
	success					exception;
	error					exception;

	tweekappdate			integer;
	tweeksystemdate			integer;

	tmonthappdate			integer;
	tmonthsystemdate		integer;

	tquarterappdate			integer;
	tquartersystemdate		integer;

	tyearappdate			integer;
	tyearsystemdate			integer;
begin

	if p_appdate = p_systemdate then
		raise success;
	end if;

	if p_frequency = 'D' then
		raise success;
	end if;--p_frequency = 'D'

	if p_frequency = 'W' then

		tweekappdate := to_number(to_char(sfactualweek(p_appdate), 'W'));
		tweeksystemdate := to_number(to_char(sfactualweek(p_systemdate), 'W'));

		if tweekappdate <> tweeksystemdate then
			raise error;
		else
			raise success;
		end if;
	end if;--p_frequency = 'W'

	if p_frequency = 'F' then

		tweekappdate := to_number(to_char(sfactualweek(p_appdate), 'W'));
		tweeksystemdate := to_number(to_char(sfactualweek(p_systemdate), 'W'));

		if tweekappdate in (1,2) then
			if tweeksystemdate in (1,2) then
				raise success;
			else
				raise error;
			end if;
		else
			if tweeksystemdate in (3,4) then
				raise success;
			else
				raise error;
			end if;
		end if;
	end if;--p_frequency = 'F'

	if p_frequency = 'M' then
		tmonthappdate := to_number(to_char(p_appdate, 'MM'));
		tmonthsystemdate := to_number(to_char(p_systemdate, 'MM'));

		if tmonthappdate = tmonthsystemdate then
			raise success;
		else
			raise error;
		end if;
	end if;--p_frequency = 'M'

	if p_frequency = 'Q' then
		tquarterappdate := to_number(to_char(p_appdate, 'Q'));
		tquartersystemdate := to_number(to_char(p_systemdate, 'Q'));

		if tquarterappdate = tquartersystemdate then
			raise success;
		else
			raise error;
		end if;
	end if;--p_frequency = 'Q'

	if p_frequency = 'H' then
		tquarterappdate := to_number(to_char(p_appdate, 'Q'));
		tquartersystemdate := to_number(to_char(p_systemdate, 'Q'));

		if tquarterappdate in (1,2) then
			if tquartersystemdate in (1,2) then
				raise success;
			else
				raise error;
			end if;
		else
			if tquartersystemdate in (3,4) then
				raise success;
			else
				raise error;
			end if;
		end if;
	end if;--p_frequency = 'H'

	if p_frequency = 'Y' then
		tyearappdate := to_number(to_char(p_appdate, 'YYYY'));
		tyearsystemdate := to_number(to_char(p_systemdate, 'YYYY'));

		if tyearappdate = tyearsystemdate then
			raise success;
		else
			raise error;
		end if;
	end if;--p_frequency = 'Y'

	pkgerror.errorcode 		:= 'I-SUCCESS';
	return true;

exception
	when success then
		pkgerror.errorcode 		:= 'I-SUCCESS';
		return true;
	when error then
		pkgerror.errorcode 		:= 'I-SUCCESS';
		return true;
	when others then
		pkgerror.errorcode 		:= 'E-SQLERR';
		pkgerror.description 	:= 'error in general exception of sfisinperiod ' || substr(sqlerrm,1,100);
		pkgerror.errornumber 	:= '20058';
		pkgerror.procedurename 	:= 'spisinperiod';
		return false;
end sfisinperiod;

function sfvalidpricedate  return boolean
is

		blnreturn			boolean;
		tquarter			integer;
		tmonth				integer;
		tweek				integer;
		tday				integer;
		back				exception;
		tmonthlastpricedate	integer;
		tweeklastpricedate	integer;


begin

	--this function should check if pkoutpricedate is valid
	--i.e. this should meet all the prelim checks happening in spcmntaskrecurrenceprice for price
	pkpricefound := false;

	if pkoutpricedate is null then
		return true;
	end if;

	--this is not the cycle for the transaction date
	if pkoutpricedate < pktxndate then
		pkoutpricedate := null;
		return true;
	end if;

	if pklastworkingday = 0 then
		IF pkHSBCSpecific <> 0 THEN
		Dbg('pkoutpricedate :'||pkoutpricedate||' pkHolidayRule: '||pkHolidayRule);
		Dbg('pkTempPriceHoliday :'||pkTempPriceHoliday||' pkTempPriceDate :'||pkTempPriceDate);
			IF pkHolidayRule = 'A' AND NOT (pkoutpricedate between pkstartperiod and pkendperiod) AND pkTempPriceHoliday = 1 THEN
				NULL;
			ELSIF not (pkoutpricedate between pkstartperiod and pkendperiod) then
				return true;
			End If;
		ELSE
			if not (pkoutpricedate between pkstartperiod and pkendperiod) then
				return true;
			end if;
		END IF;
		if pkpricefreq = 'F' then
			tweek := to_number(to_char(sfactualweek(pkoutpricedate), 'W'));

			if tweek in (3,4) then
				tweek := tweek -2;
			end if;--if tweek in (3,4)

			if tweek <> pkweek then
				return true;
			end if;--tweek <> pkweek
		end if;


		if pkpricefreq = 'M' then
			if pklastworkingday = 0 then
				if nvl(pkweek, -1) <> -1 then
					tweek := to_number(to_char(sfactualweek(pkoutpricedate), 'W'));
					if tweek <> pkweek then
						return true;
					end if;
				end if;
			end if;
		end if;

		if pkpricefreq = 'Q' then
			if pklastworkingday = 0 then
				tquarter := to_number(to_char(pkoutpricedate, 'Q'));
				tmonth := to_number(to_char(pkoutpricedate, 'MM'));
				tmonth := tmonth - ((tquarter-1)*3);
				if tmonth <> pkmonth then
					return true;
				end if;

				if nvl(pkweek, -1) <> -1 then
					tweek := to_number(to_char(sfactualweek(pkoutpricedate), 'W'));
					if tweek <> pkweek then
						return true;
					end if;
				end if;
			end if;
		end if;

		if pkpricefreq = 'H' then
			if pklastworkingday = 0 then
				tmonth := to_number(to_char(pkoutpricedate, 'MM'));
				if tmonth > 6 then
					tmonth := tmonth - 6;
				end if;
				if tmonth <> pkmonth then
					return true;
				end if;

				if nvl(pkweek, -1) <> -1 then
					tweek := to_number(to_char(sfactualweek(pkoutpricedate), 'W'));
					if tweek <> pkweek then
						return true;
					end if;
				end if;
			end if;
		end if;

		if pkpricefreq = 'Y' then
			if pklastworkingday = 0 then
				tmonth := to_number(to_char(pkoutpricedate, 'MM'));
				if tmonth <> pkmonth then
					return true;
				end if;

				if nvl(pkweek, -1) <> -1 then
					tweek := to_number(to_char(sfactualweek(pkoutpricedate), 'W'));
					if tweek <> pkweek then
						return true;
					end if;
				end if;
			end if;
		end if;

	else --of pklastworkingday

		if not (pkoutpricedate between pkstartperiod and pkendperiod) then
			return true;
		end if;

	end if;

	pkpricefound := true;

	pkgerror.errorcode 		:= 'I-SUCCESS';
	return true;

exception
	when others then
		pkgerror.errorcode 		:= 'E-SQLERR';
		pkgerror.description 	:= 'error in general exception of sfisinperiod ' || substr(sqlerrm,1,100);
		pkgerror.errornumber 	:= '20058';
		pkgerror.procedurename 	:= 'spisinperiod';
		return false;
end sfvalidpricedate;

procedure spgetstartendforweek(p_startperiod date)
as

ttempdate	date;
tstart		date;
tend		date;
handleerr exception;
begin

	if pkpricefreq = 'F' then

		if p_startperiod = pkcurstartperiod then
			--this is the first fortnight case
			if pkweek = 1 then
				if not sfcalstartendperiod ('W',pkcurstartperiod,pkstartperiod,pkendperiod,true) then
					raise handleerr;
				end if;
			elsif pkweek = 2 then
				if not sfcalstartendperiod ('W',pkcurstartperiod,pkstartperiod,pkendperiod,true) then
					raise handleerr;
				end if;
				if not sfcalstartendperiod ('W',pkendperiod+1,pkstartperiod,pkendperiod) then
					raise handleerr;
				end if;
			end if;
		else
			pkstartperiod := pkcurstartperiod -1 + ((pkweek -1) * 7) + 1;
			pkendperiod := pkcurstartperiod -1 + (pkweek * 7);
		end if;
	else

		--p_startperiod would always be the start of a particular month
		ttempdate := p_startperiod;
		for i in 1..pkweek loop
			if not sfcalstartendperiod ('W',ttempdate,tstart,tend,true) then
				raise handleerr;
			end if;
			ttempdate := tend + 1;
		end loop;

		pkstartperiod := tstart;
		pkendperiod := tend;

	end if;


	Dbg('spgetstartendforweek - pkstartperiod ' || pkstartperiod);
	Dbg('spgetstartendforweek - pkendperiod ' || pkendperiod);

	pkgerror.errorcode 		:= 'I-SUCCESS';

exception
	when others then
		pkgerror.errorcode 		:= 'E-SQLERR';
		pkgerror.description 	:= 'error in general exception of spcmntaskrecurrenceprice ' || substr(sqlerrm,1,100);
		pkgerror.errornumber 	:= '20058';
		pkgerror.procedurename 	:= 'spgetstartendforweek';
		return;
end spgetstartendforweek;


procedure spgetflexiblefreq
as
begin

	--pkcurstartperiod (for this start period get the flexible frequency period)

	if pkpricefreq = 'W' then
		pkstartperiod := pkcurstartperiod;
		pkendperiod := pkcurendperiod;
	end if;

	if pkpricefreq = 'F' then
		pkstartperiod := pkcurstartperiod;
		pkendperiod := pkcurendperiod;

		if nvl(pkweek, -1) <> -1 then
			spgetstartendforweek(pkstartperiod);
			if pkgerror.errorcode <> 'I-SUCCESS' then
				return;
			end if;
		end if;
	end if;

	if pkpricefreq = 'M' then
		pkstartperiod := pkcurstartperiod;
		pkendperiod := pkcurendperiod;

		if nvl(pkweek, -1) <> -1 then
			spgetstartendforweek(pkstartperiod);
			if pkgerror.errorcode <> 'I-SUCCESS' then
				return;
			end if;
		end if;
	end if;

	if pkpricefreq = 'Q' then
		pkstartperiod := add_months(pkcurstartperiod , pkmonth -1);
		pkendperiod := last_day(pkstartperiod);

		if nvl(pkweek, -1) <> -1 then
			spgetstartendforweek(pkstartperiod);
			if pkgerror.errorcode <> 'I-SUCCESS' then
				return;
			end if;
		end if;
	end if;

	if pkpricefreq = 'H' then
		pkstartperiod := add_months(pkcurstartperiod , pkmonth -1);
		pkendperiod := last_day(pkstartperiod);

		if nvl(pkweek, -1) <> -1 then
			spgetstartendforweek(pkstartperiod);
			if pkgerror.errorcode <> 'I-SUCCESS' then
				return;
			end if;
		end if;
	end if;

	if pkpricefreq = 'Y' then
		pkstartperiod := add_months(pkcurstartperiod , pkmonth -1);
		pkendperiod := last_day(pkstartperiod);

		if nvl(pkweek, -1) <> -1 then
			spgetstartendforweek(pkstartperiod);
			if pkgerror.errorcode <> 'I-SUCCESS' then
				return;
			end if;
		end if;
	end if;


	Dbg('spgetflexiblefreq - pkstartperiod ' || pkstartperiod);
	Dbg('spgetflexiblefreq - pkendperiod ' || pkendperiod);

	pkgerror.errorcode := 'I-SUCCESS';

exception
	when others then
		pkgerror.errorcode 		:= 'E-SQLERR';
		pkgerror.description 	:= 'error in general exception of spcmntaskrecurrenceprice ' || substr(sqlerrm,1,100);
		pkgerror.errornumber 	:= '20058';
		pkgerror.procedurename 	:= 'spgetdate';
		return;
end spgetflexiblefreq;


--spgetdate would just add pkday to  pkstartperiod based on the calendar
procedure spgetdate (p_startdate date)
as
tholiday			number;
tpreviousworkdate	date;
tnextworkdate		date;
ttempdate			date;
tlastdayofmonth		number;
tday				number;

getdateerr	exception;
tPrevTempDate		DATE;
tNextTempDate		DATE;

begin

	pkoutpricedate := null;
	pkexitctr := pkexitctr + 1;

	if not sfcalstartendperiod (pkpricefreq,p_startdate ,pkcurstartperiod,pkcurendperiod) then
		raise getdateerr;
	end if;

	--get the flexible freq ... to assign pkstartperiod and pkendperiod
	--e.g. 2 week of month .. pkstartperiod and pkendperiod would be the start and end of 2 week
	if pklastworkingday = 0 then

		spgetflexiblefreq;

		if pkgerror.errorcode <> 'I-SUCCESS' then
			return;
		end if;

		if pkcalendarbasis = 'C' then
			Dbg('--actual calendar--');

			if pkpricewithweek then
				ttempdate := (pkstartperiod - 1) + pkday;
			else
				tlastdayofmonth := to_number(to_char(last_day(pkstartperiod), 'DD'));
				if pkday >= tlastdayofmonth then
					ttempdate := last_day(pkstartperiod);
				else
					ttempdate := (pkstartperiod - 1) + pkday;
				end if;
			end if;
			Dbg('ttempdate :'||ttempdate);
			If pkHSBCSpecific <> 0 Then
				pkTempPriceDate := NULL;
				pkTempPriceHoliday := 0;
				If pkholidayrule = 'A' 	Then
					If  pkpricefreq = 'W'  Then
						pkTempPrevPrice := ttempdate - 7;
					End If;
					If sfFMGIsHoliday(to_char(pkTempPrevPrice,'dd/mm/yyyy'),pkfundid,'F') Then
						spFMGGetNextWorkDate(  pkTempPrevPrice
									 , 1
									 , tnextworkdate
									 , pkgerror.errorcode
									 , pkgerror.description
									 , pkModuleID
									 , pkFundID
									 , 'F');
						If pkgerror.errorcode = 'I-SUCCESS' Then
							If tnextworkdate = pktxndate Then
								ttempdate := pkTempPrevPrice;
							End If;
						Else
							Dbg('spFMGGetCalendarDetails - Failure');
						End If;

					End If;
				ElsIf pkholidayrule = 'P' 	Then
					Dbg('Coming To Weekly Previous Rule');
					tday := to_number(to_char(pktxndate, 'D'));
					BEGIN
						If TO_CHAR(sfactualweek(ttempdate),'W') = TO_CHAR(sfactualweek(pktxndate),'W') AND tday > pkDay THEN
							ttempdate := ttempdate + 7;
						End If;
					EXCEPTION
						WHEN OTHERS THEN
							Dbg('Error Bumm :'||SQLERRM);
					END;
				End If;
			End If;
			spfmggetcalendardetails(ttempdate
									, 1                --ipnumberofdayspre
									, 1                --ipnumberofdaysnext
									, pkmoduleid
									, tholiday
									, tpreviousworkdate
									, tnextworkdate
									, pkgerror.errorcode
									, pkgerror.description
									, pkfundid
									, 'F'
									);
			Dbg('tholiday :'||tholiday||' pkholidayrule:'||pkholidayrule);
			if tholiday = 0 then
				pkoutpricedate := ttempdate;
			else
				pkTempPriceDate := ttempdate;
				pkTempPriceHoliday := tholiday;
				if pkholidayrule = 'P' then
					pkoutpricedate := tpreviousworkdate;
				elsif pkholidayrule = 'A' then
					pkoutpricedate := tnextworkdate;
				end if;
			end if;

		elsif pkcalendarbasis = 'F' then
			Dbg('--fund calendar--');

			if pkpricewithweek then

				ttempdate := pkstartperiod - 1;

				spfmggetnextworkdate(ttempdate
									, pkday
									, tnextworkdate
									, pkgerror.errorcode
									, pkgerror.description
									, pkmoduleid
									, pkfundid
									,'F'
									);

				if pkgerror.errorcode <> 'I-SUCCESS' then
					return;
				end if;

				pkoutpricedate := tnextworkdate;

			else

				tlastdayofmonth := to_number(to_char(last_day(pkstartperiod), 'DD'));
				if pkday >= tlastdayofmonth then
					--In this case the date will always be the last day of the month
					--For e.g. if the Price day is 31, in February the value of tdate should be 28-Feb for non-leap year
					--and 29-Feb for leap year
					--Similarly if the Price day is 31, in September, the value of tdate should be 30-Sep
					ttempdate := last_day(pkstartperiod);

					Dbg('EOM');

					spfmggetcalendardetails(ttempdate--ipappdate
											, 1                --ipnumberofdayspre
											, 1                --ipnumberofdaysnext
											, pkmoduleid
											, tholiday
											, tpreviousworkdate
											, tnextworkdate
											, pkgerror.errorcode
											, pkgerror.description
											, pkfundid
											, 'F'
											);

					if pkgerror.errorcode <> 'I-SUCCESS' then
						return;
					end if;

					if tholiday = 0 then
						pkoutpricedate := ttempdate;
					else
						if pkholidayrule = 'P' then
							pkoutpricedate := tpreviousworkdate;
						end if;
					end if;

				else--pkday < tlastdayofmonth
					ttempdate := pkstartperiod -1;

					spfmggetnextworkdate(ttempdate
										, pkday
										, tnextworkdate
										, pkgerror.errorcode
										, pkgerror.description
										, pkmoduleid
										, pkfundid
										,'F'
										);

					if pkgerror.errorcode <> 'I-SUCCESS' then
						return;
					end if;

					pkoutpricedate := tnextworkdate;

				end if;
			end if;

		elsif pkcalendarbasis = 'S' then
			Dbg('--system calendar--');

			if pkpricewithweek then

				ttempdate := pkstartperiod - 1;

				spfmggetnextworkdate(ttempdate
									, pkday
									, tnextworkdate
									, pkgerror.errorcode
									, pkgerror.description
									, pkmoduleid
									, 'SYSTEM'
									,'S'
									);

				if pkgerror.errorcode <> 'I-SUCCESS' then
					return;
				end if;

			else

				tlastdayofmonth := to_number(to_char(last_day(pkstartperiod), 'DD'));

				if pkday >= tlastdayofmonth then

					ttempdate := last_day(pkstartperiod);
					tnextworkdate := ttempdate;

				else

					ttempdate := pkstartperiod -1;

					spfmggetnextworkdate(ttempdate
										, pkday
										, tnextworkdate
										, pkgerror.errorcode
										, pkgerror.description
										, pkmoduleid
										, 'SYSTEM'
										,'S'
										);

					if pkgerror.errorcode <> 'I-SUCCESS' then
						return;
					end if;

				end if;

			end if;

			--before getting the fund holiday rule check if the arrived date is in the same period as pkstartperiod
			if not sfisinperiod(pkstartperiod
								, tnextworkdate
								, pkpricefreq
								, pkpricewithweek
								) then

				if pkgerror.errorcode <> 'I-SUCCESS' then
					return;
				else
					pkoutpricedate := null;
				end if;
			else
				Dbg('Are we into the Else Condition of sfisinperiod:'||ttempdate ||':::'||tnextworkdate );

				--check for fund holiday for tnextworkdate
				If pkHSBCSpecific <> 0 Then
					pkTempPriceDate := NULL;
					pkTempPriceHoliday := 0;
					If pkpricefreq = 'W'  then
					   If ( tnextworkdate - ttempdate ) > 7 Then
							Dbg('Spkday' || pkday);
							tday := to_number(to_char(tnextworkdate, 'D'));
							ttempdate := tnextworkdate - tday;
							Dbg('ttempdate' || ttempdate);
					   Else
							tPrevTempDate := ttempdate - 7;
							Dbg('tPrevTempDate' || tPrevTempDate);
							spfmggetnextworkdate(tPrevTempDate
										, pkday
										, tNextTempDate
										, pkgerror.errorcode
										, pkgerror.description
										, pkmoduleid
										, 'SYSTEM'
										,'S'
										);
							Dbg('tNextTempDate' || tNextTempDate);
							Dbg('tnextworkdate' || tnextworkdate);
							If tNextTempDate = pktxndate Then
								NULL;
							Else
								ttempdate := tnextworkdate;
							End If;
					   End If;
					ELSE 						--pkpricefreq = 'W'
						ttempdate := tnextworkdate;
					End If; 					--pkpricefreq = 'W'
				Else
					ttempdate := tnextworkdate;
				End If;

				Dbg('Check before spfmggetcalendardetails ttempdate' || ttempdate);
				spfmggetcalendardetails(ttempdate --ipappdate
										, 1                --ipnumberofdayspre
										, 1                --ipnumberofdaysnext
										, pkmoduleid
										, tholiday
										, tpreviousworkdate
										, tnextworkdate
										, pkgerror.errorcode
										, pkgerror.description
										, pkfundid
										, 'F'
								);

				if tholiday = 0 then
					pkoutpricedate := ttempdate;
				else
					pkTempPriceDate := ttempdate;
					pkTempPriceHoliday := tholiday;
					if pkholidayrule = 'P' then
						pkoutpricedate := tpreviousworkdate;
					elsif pkholidayrule = 'A' then
						pkoutpricedate := tnextworkdate;
					end if;
				end if;

			end if;
		end if;

	else -- else of pklastworkingday

		pkstartperiod := pkcurstartperiod;
		pkendperiod := pkcurendperiod;

		--get the last date based on day factor
		tday := to_number(to_char(pkendperiod, 'D'));

		if tday >= pkday then
			ttempdate := pkendperiod - (tday-pkday);
		else
			ttempdate := pkendperiod - (7+(tday-pkday));
		end if;--tday

		if pkcalendarbasis = 'C' then
			pkTempPriceDate := NULL;
			pkTempPriceHoliday := 0;
			spfmggetcalendardetails(ttempdate			--ipappdate
									, 1                --ipnumberofdayspre
									, 1                --ipnumberofdaysnext
									, pkmoduleid
									, tholiday
									, tpreviousworkdate
									, tnextworkdate
									, pkgerror.errorcode
									, pkgerror.description
									, pkfundid
									, 'F'
									);

			if pkgerror.errorcode <> 'I-SUCCESS' then
				return;
			end if;

			if tholiday = 0 then
				pkoutpricedate := ttempdate;
			else
				pkTempPriceDate := ttempdate;
				pkTempPriceHoliday := tholiday;
				if pkholidayrule = 'P' then
					pkoutpricedate := tpreviousworkdate;
				elsif pkholidayrule = 'A' then
					pkoutpricedate := tnextworkdate;
				end if;
			end if;

		elsif pkcalendarbasis = 'F' then

			ttempdate := ttempdate + 7;

			while ttempdate >= pkstartperiod
			loop

				ttempdate := ttempdate - 7;

				if ttempdate < pkstartperiod then
					pkoutpricedate := null; --price not available in the frequence
					exit;
				end if;

				if not sffmgisholiday(to_char(ttempdate,'dd/mm/yyyy')
										, pkfundid
										, 'F'
										) then

					pkoutpricedate := ttempdate;
					exit;
				end if;
			end loop;

		elsif pkcalendarbasis = 'S' then
			Dbg('----------temp date to start --------- ' || to_char(ttempdate,'dd/MM/YYYY'));

			ttempdate := ttempdate + 7;

			while ttempdate >= pkstartperiod
			loop

				ttempdate := ttempdate - 7;

				if ttempdate < pkstartperiod then
					pkoutpricedate := null; --price not available in the frequence
					Dbg('temp date exit due to non availability ');
					exit;
				end if;

				Dbg('temp date in loop -----> ' || to_char(ttempdate,'dd/MM/YYYY'));

				if not sffmgisholiday(to_char(ttempdate,'dd/mm/yyyy')
										, 'SYSTEM'
										, 'S'
										) then

					pkoutpricedate := ttempdate;
					exit;
				end if;
			end loop;

			Dbg('pkoutpricedate -----> ' || to_char(pkoutpricedate,'dd/MM/YYYY'));

			if pkoutpricedate is not null then
				ttempdate := pkoutpricedate;
				spfmggetcalendardetails(ttempdate			--ipappdate
										, 1                --ipnumberofdayspre
										, 1                --ipnumberofdaysnext
										, pkmoduleid
										, tholiday
										, tpreviousworkdate
										, tnextworkdate
										, pkgerror.errorcode
										, pkgerror.description
										, pkfundid
										, 'F'
										);

				if pkgerror.errorcode <> 'I-SUCCESS' then
					return;
				end if;

				if tholiday = 0 then
					pkoutpricedate := ttempdate;
				else
					if pkholidayrule = 'P' then
						pkoutpricedate := tpreviousworkdate;
					elsif pkholidayrule = 'A' then
						pkoutpricedate := tnextworkdate;
					end if;
				end if;
			end if;
		end if;

	end if;-- of pklastworkingday

	if not sfvalidpricedate then
		Dbg('sfvalidpricedate failed...');
		raise getdateerr;
	end if;

	--recursive call to the procedure if the price is not found
	if pkpricefound = false then
		Dbg(' ----- Price not found in the current period -----');
		if pkexitctr = 1000 then --hardcoded
			return;
		end if;
		--assign the start date of the next period
		Dbg(' ----- Recursive call -----');

		spgetdate(pkcurendperiod+1);

		if pkgerror.errorcode <> 'I-SUCCESS' then
			return;
		end if;
	end if;

	pkgerror.errorcode 		:= 'I-SUCCESS';

exception
	when getdateerr then
		return;
	when others then
		pkgerror.errorcode 		:= 'E-SQLERR';
		pkgerror.description 	:= 'error in general exception of spcmntaskrecurrenceprice ' || substr(sqlerrm,1,100);
		pkgerror.errornumber 	:= '20058';
		pkgerror.procedurename 	:= 'spgetdate';
		return;
end spgetdate;

procedure spuserdef (ipTxnDate 	IN 	consolidatedtxntbl.transactiondate%Type,
		     opUserdefDate	OUT  consolidatedtxntbl.frompricedate%Type)
	as
	pkgUDPricedate				FUNDUSERDEFINEDPRICEDATESTBL.PRICEDATE%TYPE;
	pkgUDCalcPricedate			FUNDUSERDEFINEDPRICEDATESTBL.PRICEDATE%TYPE;
	holidayentitytype			HOLIDAYTBL.ENTITYTYPE%TYPE;
	holidayentityid				HOLIDAYTBL.ENTITYID%TYPE;
	tpreviousworkdate			sysparamtbl.datetoday%type;
	tnextworkdate				sysparamtbl.datetoday%type;
	tholiday				fundcalendarinfotbl.fundholiday%type;
	noPriceDate				exception;
	success					exception;
	tfind					INTEGER;
	terrorcode				spresulttbl.errorcode%Type;
	terrorMessage				spresulttbl.Description%Type;
	begin


	SELECT  MIN(pricedate)
		INTO pkgUDPricedate
		FROM FUNDUSERDEFINEDPRICEDATESTBL A,
	        FUNDDEMOGRAPHICSTBL B
	        WHERE a.FUNDID = pkfundid
		AND a.FUNDID = b.FUNDID
		--AND A.AUTH_STAT ='A'
		AND B.AUTH_STAT='A'
		AND A.RULEEFFECTIVEDATE = B.RULEEFFECTIVEDATE
		AND A.PRICEDATE >= ipTxnDate
		-- Added for getting the Fund Rule which was effective at the time of transaction
		AND A.Ruleeffectivedate = (SELECT MAX(FD.RuleeffectiveDate)
                				  	 FROM FunddemographicsTbl FD
                					WHERE FD.RuleeffectiveDate <= ipTxnDate
                					  AND FD.FundID = pkfundid
                					  AND FD.AUTH_STAT = 'A');
	Dbg(' Holiday rule is '||pkholidayrule);
	--To get the next/prev work date for the holiday rules
	if pkcalendarbasis = 'S' then
		holidayentitytype := 'S';
		holidayentityid := 'SYSTEM';
	elsif pkcalendarbasis = 'F' then
		holidayentitytype := 'F';
		holidayentityid := pkfundid;
	end if;
	--To get the next/prev work date for the holiday rules


	if pkcalendarbasis in ('S','F') then
			Dbg(' Entity Type '||holidayentitytype);

		terrorcode := '2000';
		terrormessage := 'Error calling sfFmgIsHoliday';
		if sfFmgIsHoliday(to_char(pkgUDpricedate,'dd/mm/yyyy'),holidayentityid,holidayentitytype) then
			Dbg(' AM I HERE ');

			if pkholidayrule = 'A' then
				spfmggetnextworkdate(pkgUDpricedate
						     ,1
						     , opUserdefDate
						     , terrorcode
						     , terrormessage
						     , pkmoduleid
						     , holidayentityid
						     , holidayentitytype					     									);
				if pkgerror.errorcode <> 'I-SUCCESS' then
					return;
				end if;
			elsif pkholidayrule = 'P' then
				Dbg(' I AM HERE PREVIOUS');
				spfmggetprevworkdate(pkgUDpricedate
						     ,1
						     , opUserdefDate
						     , terrorcode
						     , terrormessage
						     , pkmoduleid
						     , holidayentityid
						     , holidayentitytype					     									);
				if pkgerror.errorcode <> 'I-SUCCESS' then
					return;
				end if;
			end if;
		else
			opUserdefDate := pkgUDpricedate;
		end if;

		if holidayentitytype = 'S' then

			spfmggetcalendardetails(opUserdefDate  --ipappdate
						, 1                --ipnumberofdayspre
						, 1                --ipnumberofdaysnext
						, pkmoduleid
						, tholiday
						, tpreviousworkdate
						, tnextworkdate
						, terrorcode
						, terrormessage
						, pkfundid
						, 'F'
						);

			if pkgerror.errorcode <> 'I-SUCCESS' then
				return;
			end if;
			--Check if it is a holiday first and then assign the dates

			if tholiday = 1 then
				if pkholidayrule = 'A' then
					opUserdefDate := tnextworkdate;
				elsif pkholidayrule = 'P' then
					opUserdefDate := tpreviousworkdate;
				end if;
			else
				opUserdefDate := pkgUDPricedate;
			end if;
		end if;
	elsif pkcalendarbasis = 'C' then
		spfmggetcalendardetails(pkgUDpricedate  --ipappdate
	 				, 1                --ipnumberofdayspre
					, 1                --ipnumberofdaysnext
					, pkmoduleid
					, tholiday
					, tpreviousworkdate
					, tnextworkdate
					, terrorcode
				     	, terrormessage
					, pkfundid
					, 'F'
					);

		if pkgerror.errorcode <> 'I-SUCCESS' then
			return;
		end if;
		--Check if it is a holiday first and then assign the dates
		if tholiday = 1 then
			if pkholidayrule = 'A' then
				opUserdefDate := tnextworkdate;
			elsif pkholidayrule = 'P' then
				opUserdefDate := tpreviousworkdate;
			end if;
		else
			opUserdefDate := pkgUDPricedate;
		end if;
	end if;


	exception
			when no_data_found then
			pkgerror.errorcode 	:= 'E-NODATAFOUND';
			pkgerror.description 	:= 'No record found in userdefinedpricedatestbl ' || substr(sqlerrm,1,100);
			pkgerror.errornumber 	:= '20058';
			pkgerror.procedurename 	:= 'spgetforwardpricedate_custom.spuserdef';

			when others then
			pkgerror.errorcode 	:= 'E-SQLERR';
			pkgerror.description 	:= terrormessage || substr(sqlerrm,1,100);
			pkgerror.errornumber 	:= '20058';
			pkgerror.procedurename 	:= 'spgetforwardpricedate_custom.spuserdef';
			return;

	end spuserdef;

procedure spprice
as
	blnreturn			boolean;
	tquarter			integer;
	tmonth				integer;
	tweek				integer;
	tday				integer;
	back				exception;
	tmonthlastpricedate	integer;
	tweeklastpricedate	integer;
	sppriceerr			exception;
	opUserdefDate		consolidatedtxntbl.frompricedate%Type;

begin

	if nvl(pklastworkingday, 0) <> 0 then
		if pkpricefreq in ('D', 'W', 'F') then
			pkgerror.errorcode 		:= 'E-LASTWKDAY';
			pkgerror.description 	:= 'price can come on last day (monday-friday) in a month, quarter, half-yearly and yearly only';
			pkgerror.errornumber 	:= '20058';
			pkgerror.procedurename 	:= 'spprice';
			return;
		end if;--pkpricefreq

		if pkday > 7 then
			pkgerror.errorcode 		:= 'E-INVPRIDATE';
			pkgerror.description 	:= 'invalid price day';
			pkgerror.errornumber 	:= '20099';
			pkgerror.procedurename 	:= 'spprice';
			return;
		end if;--pkday
	else
		pklastworkingday := 0;
	end if;--pklastworkingday

	pkpricefound := false; --initialize
	pkexitctr := 0;

	if pkpricefreq = 'D' then
		pkoutpricedate := pktxndate;
		return;
	end if;
	if pkpricefreq = 'U' then
		spuserdef (pktxndate,opUserdefDate);
		pkoutpricedate := opUserdefDate;
		return;
	end if;
	--for remaining frequencies....
	if pkpricefreq in ('M','Q','H','Y') and nvl(pkweek,-1) = -1 then
		pkpricewithweek := false;
	end if;

	spgetdate (pktxndate);

	if pkgerror.errorcode <> 'I-SUCCESS' then
		return;
	end if;

	pkgerror.errorcode 		:= 'I-SUCCESS';

exception
	when others then
		pkgerror.errorcode 		:= 'E-SQLERR';
		pkgerror.description 	:= 'error in general exception of spcmntaskrecurrenceprice ' || substr(sqlerrm,1,100);
		pkgerror.errornumber 	:= '20058';
		pkgerror.procedurename 	:= 'spprice';
		return;
end spprice;


begin

	Dbg('-------------------------------- start of spgetforwardpricedate_custom ------------------------------');
	SpCmnCheckClientCtry('FPHOLIDAYRULE',pkHSBCSpecific,ipModuleID);
	spprice;

	if pkgerror.errorcode <> 'I-SUCCESS' then
		operrorcode		:= pkgerror.errorcode;
		operrormsg		:= pkgerror.description;
		operrornumber	:= pkgerror.errornumber;
		operrorproc		:= pkgerror.procedurename;
		return;
	end if;
	operrorcode 	:= 'I-SUCCESS';
	operrormsg 		:= 'Activity Completed Successfully';
	operrornumber 	:= 20056;
	operrorproc		:= 'spgetforwardpricedate_custom';
	oppricedate		:= pkoutpricedate;
	Dbg('Out Price date ---------- > ' || to_char(pkoutpricedate,'DD-MON-YYYY'));
	Dbg('-------------------------------- end of spgetforwardpricedate_custom ------------------------------');
	return;
exception
	when others then
		Dbg(substr(sqlerrm,1,100));
		operrorcode 	:= 'E-SQLERR';
		operrormsg 		:= 'error in general exception of spcmntaskrecurrenceprice ' || substr(sqlerrm,1,100);
		operrornumber 	:= '20058';
		operrorproc 	:= 'spgetforwardpricedate_custom';
		return;
end spgetforwardpricedate_custom;
/