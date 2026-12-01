
/* aktuelle Werte für das Jahr 2026                                                                  */
/*******************************************************************************************************/

	var aktuelles_jahr=2026;
	var rv_grenzwert=101400   		/* Rentenversicherung Bemessungsgrenze	Alt-Neu		       	*/
	var rv_durchschnitt=51944		/* Rentenversicherung Durchschnittseinkommen Alt-Neue 		*/
	var rv_bezugsgroesse=47460;		/* Bezugsgroesse Sozialversicherung, (Teilrente)  ???	       	*/

//	var umrechnung_nbl_abl=1;		/* Umrechnungsfaktor zur fiktiven RV-Anpassung NBL-ABL     ???	*/

	var rv_satz=18.6;			/* Beitragssatz Rentenversicherung                             	*/
	var pv_satz=3.6;			/* Beitragssatz Pflegeversicherung                            	*/
	var pvz_satz=0.6;			/* Zusatzbeitrag für Kinderlose in der Pflegeversicherung      	*/
	var av_satz=2.6;			/* Beitragssatz Arbeitslosenversicherung                       	*/
	var kv_grenzwert=69750			/* Kranken- und Pflegeversicherung Bemessungsgrenze            	*/
	var kv_pflichtgrenze=77400;		/* Kranken- und Pflegeversicherung Versicherungspflichtgrenze  	*/
	var kv_pflichtgrenze_vorjahr=73800;	/* Versicherungspflichtgrenze Vorjahr  	*/
	var kv_satz=14.6;			/* Beitragssatz Krankenversicherung                            	*/
	var kvs_satz=1.9;			/* Selbstbehalt Krankenversicherung                            	*/
	var kvz_satz=2.9;			/* Zusatzbeitrag Krankenversicherung                            */
	var an_pauschbetrag=1230;		/* Arbeitnehmer Pauschbetrag (Werbungskosten)                   */
	var pendlerpauschale=0.38		/* Pendlerpauschale für Arbeitsweg				*/
	var pendlerpauschale21=0.38		/* Pendlerpauschale ab 21km      				*/

	var bu_versorgung=197.75;		/* Beitragspflichtige Untergrenze für Versorgungsbezüge		*/

	var rentenwert=42.52;			/* Rentenwert 		                                	*/

	var kinderfreibetrag=9756; 		/* Kinderfreibetrag 						*/
	var inflationsrate=2.2;			/* Jahresinflationsrate		*/

						/* Grundsicherung wird jährlich neu festgelegt		       	*/
	var regelsatz1=563;			/* Regelsatz eines Erwachensenen			       	*/
	var regelsatz2=506;			/* Regelsatz bei partnerschaftlicher Wohngemeinschaft	       	*/
	var regelsatz18=451;			/* Regelsatz Kind 18 bis 24 Jahre			       	*/
	var regelsatz14_17=471;			/* Regelsatz Kind 14 bis 17 Jahre			       	*/
	var regelsatz6_13=390;			/* Regelsatz Kind 6 bis 13 Jahre			       	*/
	var regelsatz0_5=357;			/* Regelsatz Kind 0 bis 5 Jahre				       	*/

							/*  Elternunterhalt wird jährlich neu festgelegt       */
	var selbst_u=2650;			/* Selbstbehalt Unterhaltspflichtiger		       		*/
	var selbst_p=2120;			/* Selbstbehalt Partner des Unterhaltspflichtigen         	*/
	var warmmiete_u=480;			/* Anteil Warmmiete Unterhaltspflichtiger		       	*/
	var warmmiete_p=380;			/* Anteil Warmmiete Partner des Unterhaltspflichtigen       */ 	
		
		/*  Familienunterhalt wird jährlich neu festgelegt , Düsseldorfer Tabelle                               */
	
	var eigenbedarf_u=1600;			/* Eigenbedarf des Unterhaltspflichtigen                        */
	var eigenbedarf_un=1475;		/* Eigenbedarf des nicht erwerbstätigen Unterhaltspflichtigen   */

	var gl_faktor=0.6619;			/* Gleitzonenfaktor                     		       	*/
	var midigrenze=2000;			/* Gleitzone Obergrenze					       	*/
	var minigrenze=603;			/* Gleitzone Untergrenze			               	*/
	var mindestlohn=13.90;			/* Mindestlohn pro Stunde			               	*/


		/*bis Juni 2027 */
	var pfaendungsuntergrenze=1587.40; 	/* Pfändung Untergrenze						*/
	var pfaendung_oben=4866.30; 		/* Volle Pfändung über diesem Betrag		       		*/
	var pfaendung1=597.42; 			/* Erhöhung des Pfändungsfreibetrags bei 1. Person        	*/
	var pfaendung2=332.83; 			/* Erhöhung des Pfändungsfreibetrags bei 2.+n. Person     	*/

	var kindergeld12=259;			/* Kindergeld 1. und 2. Kind	      				*/
	var kindergeld3=259;			/* Kindergeld 3. Kind	      					*/
	var kindergeld4=259;			/* Kindergeld ab 4. Kind	      				*/ 

	var kinderzuschlag_max=297;	 	/* Maximaler Kinderzuschlag       	      			*/ 

	var knappschaft_grenzwert=124800;	/* Knappschaftliche Rentenversicherung                          */
		var knappschaft_satz=24.7;		/* Knappschaftliche Rentenversicherung                          */
		
	var co2_steuer=65;			/* Abgabe pro Tonne C02	  (Rechner Benzin Diesel)               */







