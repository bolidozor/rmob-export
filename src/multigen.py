#!/usr/bin/python
# -*- coding: utf-8 -*-

import os
import datetime, time
import ftplib

import paramiko
import rmob

period = 10 # in minutes
month_overlap = 3 # hours after midnight UTC on the 1st when the previous month is still updated


def getPeriods(now):
	"""Days to generate, as (date, is_actual). The actual day is always the last one."""
	periods = [(now, True)]
	if now.day == 1 and now.hour < month_overlap:
		# the last files of the previous month arrive after midnight
		periods.insert(0, (now - datetime.timedelta(days=1), False))
	return periods


if __name__ == "__main__":
	rmob = rmob.rmob()

	while True:
		start = datetime.datetime.now()
		try:
			for observatory in rmob.getObservatorys():
				rmob.setGenPreferences(observatory)
				#rmob.setGenPreferences("ZVPP")
				try:
					for station in rmob.getStations():
						for date, actual in getPeriods(datetime.datetime.now(datetime.timezone.utc)):
							try:
								print("Selected station:", station, date.strftime("%Y-%m"))
								rmob.setGenPreferences(GenYear = date.year, GenMonth = date.month, GenDay = date.day)
								rmob.setActual(actual)
								rmob.setGenPreferences_stanice(str(station))
								rmob.parseConfigData()
								rmob.parseMonthData()
								rmob.getRmobTxt()
								rmob.getRmobPlot()
								# FTP upload is done by ftp_upload.sh from cron
								print("done :::::::::::::::::::")
							except Exception as e:
								print(">>", e)
				except Exception as e:
					print(">", e)
		except Exception as e:
			print(e)
		end = datetime.datetime.now()
		print("Time elapsed: ", end - start)

		time.sleep(max(0, period * 60 - (end - start).total_seconds()))

		

