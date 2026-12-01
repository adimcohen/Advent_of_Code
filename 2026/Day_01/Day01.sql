declare @Input varchar(max) =
'57
57
55
57
76
78
57
45
43
78
43
76
43
78
57
45
57
76
43
43
76'

drop table if exists #Input

select [value]
into #Input
from string_split(replace(@Input, char(10), ''), char(13), 1)

;with i as 
	(select top 3 cast([value] as int) i
		from #Input
		group by [value]
		order by count(*) desc
	)
select product(i) Answer1
from i

;with i as 
	(select top 3 cast([value] as int) i
		from #Input
		group by [value]
		order by count(*)
	)
select product(i) Answer2
from i