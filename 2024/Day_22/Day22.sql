--Calculate the result of multiplying the secret number by 64. Then, mix this result into the secret number. Finally, prune the secret number.
--Calculate the result of dividing the secret number by 32. Round the result down to the nearest integer. Then, mix this result into the secret number. Finally, prune the secret number.
--Calculate the result of multiplying the secret number by 2048. Then, mix this result into the secret number. Finally, prune the secret number.

declare @Input varchar(max) =
'15887950
16495136
527345
704524
1553684
12683156
11100544
12249484
7753432
5908254'

drop table if exists #Buys
drop table if exists #Delta
drop table if exists #Seq
--;with rec as
--	(select 0 Buys, Scrt
--		from string_split(replace(@Input, char(10), ''), char(13))
--			cross apply (select cast([value] as bigint) Scrt) s  
--		union all
--		select Buys + 1, ((Step2 * 2048) ^ Step2) % 16777216
--		from rec r
--			cross apply (select ((Scrt * 64) ^ Scrt) % 16777216 Step1) s1
--			cross apply (select ((Step1 / 32) ^ Step1) % 16777216 Step2) s2
--		where r.Buys < 2000
--	)
--	, Final as
--	(select top 1 with Ties *
--		from rec
--		order by Buys desc
--	)
--select sum(Scrt) Answer1
--from Final
--option (maxrecursion 32767)

;with rec as
	(select 1 Buys, Scrt, ordinal SecretID
		from string_split(replace(@Input, char(10), ''), char(13), 1)
			cross apply (select cast([value] as bigint) Scrt) s  
		union all
		select Buys + 1, ((Step2 * 2048) ^ Step2) % 16777216, SecretID
		from rec r
			cross apply (select ((Scrt * 64) ^ Scrt) % 16777216 Step1) s1
			cross apply (select ((Step1 / 32) ^ Step1) % 16777216 Step2) s2
		where r.Buys < 2000 - 1
	)
select *
into #Buys
from rec
option (maxrecursion 32767)

select SecretID, Buys, Scrt, Price, Price - lag(Price, 1) over(partition by SecretID order by Buys) Delta
into #Delta
from #Buys
	cross apply (select Scrt % 10 Price) p

select SecretID, Buys, Scrt, Price, Delta
	, concat(lag(Delta, 3) over(partition by SecretID order by Buys), ',', lag(Delta, 2) over(partition by SecretID order by Buys), ',', lag(Delta, 1) over(partition by SecretID order by Buys), ',', Delta) Seq
into #Seq
from #Delta

;with i as
	(select distinct SecretID, Seq, first_value(Price) over(partition by SecretID, Seq order by Buys) Bananas
		from #Seq
		where Buys >= 4
		)
select top 1 Seq, sum(Bananas) Bananas
from i
group by Seq
order by Bananas desc